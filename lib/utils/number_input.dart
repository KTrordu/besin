import 'dart:math';
import 'package:flutter/widgets.dart';

/// Parses user input, treating both comma and dot as the decimal separator.
/// Returns null for empty, malformed, NaN or infinite input.
double? parseDecimal(String? text) {
  final value = double.tryParse((text ?? '').trim().replaceAll(',', '.'));
  return value != null && value.isFinite ? value : null;
}

/// Serving multiplier: up to 3 decimals. 0.25 → "0.25", 1.50 → "1.5"
String formatQuantity(double value) => _trimmed(value, 3);

/// Nutrition, goal or weight value: up to 2 decimals. 72.50 → "72.5"
String formatNutrient(double value) => _trimmed(value, 2);

/// Macro shown in a list or total: 1 decimal. 12.34 → "12.3"
String formatMacro(double value) => _trimmed(value, 1);

/// The weight of one serving as stored. Anything but a positive number counts
/// as unknown, so it never makes a record unreadable.
double? servingGramsFromJson(Object? json) => positiveFromJson(json);

/// A stored number that only makes sense when it is positive, otherwise null.
double? positiveFromJson(Object? json) =>
    json is num ? _positive(json.toDouble()) : null;

double? _positive(double? value) =>
    value != null && value.isFinite && value > 0 ? value : null;

/// The amount shown in a list: "150 g" when the weight of a serving is known,
/// otherwise "×1.5", or nothing for a single serving.
String amountLabel(double quantity, double? servingGrams) =>
    servingGrams != null
    ? '${formatNutrient(quantity * servingGrams)} g'
    : quantity != 1
    ? '×${formatQuantity(quantity)}'
    : '';

String _trimmed(double value, int decimals) =>
    value.toStringAsFixed(decimals).replaceFirst(RegExp(r'\.?0+$'), '');

/// Text controller for a decimal field. It remembers the exact number it was
/// filled with, so opening a form and saving it without touching the field
/// never rounds the stored value.
class DecimalController extends TextEditingController {
  DecimalController([this._original, this.format = formatNutrient])
    : super(text: _original == null ? '' : format(_original));

  final String Function(double) format;
  double? _original;

  String _textOf(double value) => format(value);
  double? _parse() => parseDecimal(text);

  /// The entered number, or null when the text is empty or not a number.
  double? get number {
    final original = _original;
    if (original != null && text == _textOf(original)) return original;
    return _parse();
  }

  /// The number the field was filled with, whatever has been typed since.
  double? get filledWith => _original;

  bool get isEdited => number != _original;

  /// The entered number, counting anything a form would reject as 0.
  double get numberOrZero => max(0, number ?? 0);

  set number(double? value) {
    _original = value;
    text = value == null ? '' : _textOf(value);
  }

  /// The typed text together with the exact number behind it, for drafts.
  Map<String, dynamic> toJson() => {'text': text, 'original': _original};

  void restore(Object? json) {
    final saved = json as Map<String, dynamic>;
    final typed = saved['text'] as String;
    _original = (saved['original'] as num?)?.toDouble();
    text = typed;
  }
}

/// Controller of a quantity field. [number] is always the serving multiplier;
/// grams are only another way to type and show it: grams = number × weight of
/// one serving. It owns [serving], the field for that weight.
class QuantityController extends DecimalController {
  QuantityController({double? quantity = 1, double? servingGrams, bool? grams})
    : serving = DecimalController(servingGrams),
      _servingGrams = _positive(servingGrams),
      _prefersGrams = grams ?? servingGrams != null,
      super(null, formatQuantity) {
    number = quantity;
    serving.addListener(_servingEdited);
  }

  /// Largest amounts that [usable] accepts.
  static const maxServings = 999.99;
  static const maxGrams = 99999.99;

  /// Whether a food that is just being added starts in grams: its values are
  /// for 100 g, so nobody thinks of it in servings.
  static bool startsInGrams(double? servingGrams) => servingGrams == 100;

  final DecimalController serving;
  double? _servingGrams;
  bool _prefersGrams;
  bool _loading = false;

  /// Null while the weight of a serving is unknown.
  double? get servingGrams => _servingGrams;

  /// Whether the text is in grams.
  bool get inGrams => _prefersGrams && _servingGrams != null;

  /// Changing the unit rewrites the text, never the quantity.
  set inGrams(bool value) => _convert(() => _prefersGrams = value);

  /// Switches to grams and enters [grams]. Only while the weight of a serving
  /// is known.
  void setGrams(double grams) {
    inGrams = true;
    number = grams / _servingGrams!;
  }

  /// The quantity if it is positive and not absurdly large, otherwise null.
  double? get usable {
    final quantity = _positive(number);
    if (quantity == null) return null;
    final tooLarge = inGrams
        ? quantity * _servingGrams! > maxGrams
        : quantity > maxServings;
    return tooLarge ? null : quantity;
  }

  @override
  String _textOf(double value) => inGrams
      ? formatNutrient(value * _servingGrams!)
      : super._textOf(value);

  @override
  double? _parse() {
    final entered = super._parse();
    if (entered == null || !inGrams) return entered;
    final quantity = entered / _servingGrams!;
    return quantity.isFinite ? quantity : null;
  }

  /// Switches to another food. Without a [quantity] the current one stays, and
  /// without [grams] the food decides about the unit.
  void setFood({
    required double? servingGrams,
    double? quantity,
    bool? grams,
  }) {
    _convert(() {
      _loading = true;
      serving.number = servingGrams;
      _loading = false;
      _servingGrams = _positive(servingGrams);
      _prefersGrams = grams ?? startsInGrams(servingGrams);
    });
    if (quantity != null) number = quantity;
  }

  /// The weight of a serving turned out to be [servingGrams]. An amount typed
  /// in grams stays, everything else keeps the quantity.
  void changeServing(double? servingGrams) {
    final before = _servingGrams;
    final quantity = number;
    final grams = inGrams && quantity != null ? quantity * before! : null;
    if (servingGrams == before) return;
    serving.number = servingGrams;
    if (grams != null && inGrams) number = grams / _servingGrams!;
  }

  void _servingEdited() {
    if (_loading) return;
    final grams = _positive(serving.number);
    if (grams != _servingGrams) _convert(() => _servingGrams = grams);
  }

  void _convert(void Function() change) {
    final quantity = number;
    change();
    if (quantity != null) number = quantity;
    notifyListeners(); // the unit may change while the text does not
  }

  @override
  Map<String, dynamic> toJson() => {
    ...super.toJson(),
    'grams': _prefersGrams,
    'serving': serving.toJson(),
  };

  /// Drafts written before grams existed have neither a unit nor a weight.
  @override
  void restore(Object? json) {
    final saved = json as Map<String, dynamic>;
    if (saved['serving'] case final weight?) {
      _loading = true;
      try {
        serving.restore(weight);
      } finally {
        _loading = false;
      }
      _servingGrams = _positive(serving.number);
    }
    _prefersGrams = saved['grams'] == true;
    super.restore(json);
    notifyListeners();
  }

  @override
  void dispose() {
    serving.dispose();
    super.dispose();
  }
}
