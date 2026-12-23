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

  /// The entered number, or null when the text is empty or not a number.
  double? get number {
    final original = _original;
    if (original != null && text == format(original)) return original;
    return parseDecimal(text);
  }

  /// The entered number, counting anything a form would reject as 0.
  double get numberOrZero => max(0, number ?? 0);

  set number(double? value) {
    _original = value;
    text = value == null ? '' : format(value);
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
