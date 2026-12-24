import 'number_input.dart';

/// Keeps the totals of a logged meal in step with its quantity. Each value is
/// computed from what was last entered for it, never from a scaled or rounded
/// one, so that 150 → 15 → 150 ends where it began. Does the same for the
/// amounts of the ingredients when only a part of a recipe is eaten.
class TotalsScaler {
  /// Does nothing unless [enabled]: the values of a new meal are per serving.
  TotalsScaler(
    this._quantity, {
    required this.enabled,
    Map<String, double> hidden = const {},
  }) : _appliedQuantity = _quantity.usable,
       _hidden = hidden {
    _hiddenFor = _appliedQuantity;
    if (enabled) _quantity.addListener(_quantityChanged);
  }

  final QuantityController _quantity;
  final bool enabled;
  final _entered = <DecimalController, ({double value, double quantity})>{};
  final _fields = <DecimalController>[];
  double? _appliedQuantity;
  Map<String, double> _hidden;
  double? _hiddenFor;
  bool _busy = false;

  /// The quantity the values belong to now. It differs from the field while
  /// that is empty or invalid.
  double? get appliedQuantity => _appliedQuantity;

  /// Values without a field, by name.
  Map<String, double> get hidden {
    final from = _hiddenFor;
    final to = _appliedQuantity;
    if (!enabled || from == null || to == null || from == to) return _hidden;
    return _hidden.map((key, value) => MapEntry(key, value * (to / from)));
  }

  set hidden(Map<String, double> values) {
    _hidden = values;
    _hiddenFor = _appliedQuantity;
  }

  void addFields(Iterable<DecimalController> fields) {
    if (!enabled) return;
    for (final field in fields) {
      _fields.add(field);
      _remember(field);
      field.addListener(() => _fieldChanged(field));
    }
  }

  /// Runs [fill], which replaces the values together with their quantity, so
  /// nothing is scaled. [quantity] is what the values belong to, if not the
  /// one in the field.
  void refill(void Function() fill, {double? quantity}) {
    _busy = true;
    try {
      fill();
    } finally {
      _busy = false;
    }
    _applyAsEntered(quantity ?? _quantity.usable);
  }

  void _applyAsEntered(double? quantity) {
    _appliedQuantity = quantity;
    _hiddenFor = quantity;
    _fields.forEach(_remember);
  }

  void _remember(DecimalController field) {
    final value = field.number;
    final quantity = _appliedQuantity;
    if (value == null || quantity == null) {
      _entered.remove(field);
    } else {
      _entered[field] = (value: value, quantity: quantity);
    }
  }

  double _scaled(({double value, double quantity}) entered) =>
      entered.value * (_appliedQuantity! / entered.quantity);

  void _fieldChanged(DecimalController field) {
    if (_busy || _appliedQuantity == null) return;
    // Also called when only the cursor moves.
    final entered = _entered[field];
    if (entered != null && field.number == _scaled(entered)) return;
    _remember(field);
  }

  void _quantityChanged() {
    final quantity = _quantity.usable;
    if (_busy || quantity == null || quantity == _appliedQuantity) return;
    // Nothing to compare with: take the values as they are.
    if (_appliedQuantity == null) return _applyAsEntered(quantity);
    _appliedQuantity = quantity;
    _busy = true;
    for (final MapEntry(key: field, value: entered) in _entered.entries) {
      field.number = _scaled(entered);
    }
    _busy = false;
  }
}
