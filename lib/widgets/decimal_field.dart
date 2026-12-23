import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../utils/number_input.dart';

/// Form field for a non-negative decimal number.
class DecimalField extends StatelessWidget {
  const DecimalField({
    super.key,
    required this.controller,
    required this.label,
    this.emptyError,
    this.allowZero = true,
    this.warning,
  });

  final TextEditingController controller;
  final String label;

  /// Shown when the field is empty; without it the field is optional.
  final String? emptyError;
  final bool allowZero;

  /// Shown below the field without stopping the form from being saved.
  final String? warning;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        helperText: warning,
        helperMaxLines: 3,
        helperStyle: TextStyle(color: Theme.of(context).colorScheme.tertiary),
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
      ),
      validator: (v) {
        if (v == null || v.trim().isEmpty) return emptyError;
        final n = parseDecimal(v);
        if (n == null) return l10n.invalidNumber;
        if (n < 0) return l10n.negativeNotAllowed;
        if (n == 0 && !allowZero) return l10n.invalidValue;
        return null;
      },
    );
  }
}
