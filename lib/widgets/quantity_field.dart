import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../utils/number_input.dart';
import 'decimal_field.dart';
import 'scale_difference.dart';

/// Quantity of a food, in servings or in grams.
class QuantityField extends StatelessWidget {
  const QuantityField({
    super.key,
    required this.controller,
    this.isRequired = false,
    this.helperText,
    this.isAccepted = false,
  });

  final QuantityController controller;

  /// Otherwise an empty field means one serving.
  final bool isRequired;
  final String? helperText;

  /// Skips the checks for a number that is already stored.
  final bool isAccepted;

  String? _validate(AppLocalizations l10n) {
    if (controller.text.trim().isEmpty) {
      return isRequired ? l10n.fieldRequired(l10n.quantityLabel) : null;
    }
    final quantity = controller.number;
    if (quantity == null) return l10n.invalidNumber;
    if (isAccepted) return null;
    if (quantity < 0) return l10n.negativeNotAllowed;
    if (quantity == 0) return l10n.invalidValue;
    if (isRequired && controller.usable == null) return l10n.invalidValue;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: controller,
      builder: (_, _) => LayoutBuilder(
        builder: (context, constraints) {
          final selector = UnitSelector(controller: controller);
          // Below the field on a narrow screen or with a large font.
          final isNarrow =
              constraints.maxWidth <
              MediaQuery.textScalerOf(context).scale(310);
          return isNarrow
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildField(l10n),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: selector,
                    ),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _buildField(l10n)),
                    const SizedBox(width: 8),
                    selector,
                  ],
                );
        },
      ),
    );
  }

  Widget _buildField(AppLocalizations l10n) => TextFormField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: controller.inGrams ? l10n.amountG : l10n.quantityLabel,
      hintText: isRequired
          ? null
          : controller.inGrams
          ? formatNutrient(controller.servingGrams!)
          : '1',
      helperText: helperText,
      helperMaxLines: 2,
      suffixIcon: controller.inGrams
          ? ScaleDifferenceButton(onGrams: controller.setGrams)
          : null,
      border: const OutlineInputBorder(),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    ),
    validator: (_) => _validate(l10n),
  );
}

/// Chooses between servings and grams. Grams can only be chosen when the
/// weight of a serving is known.
class UnitSelector extends StatelessWidget {
  const UnitSelector({super.key, required this.controller});

  final QuantityController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: controller,
      builder: (_, _) => FittedBox(
        fit: BoxFit.scaleDown,
        child: SegmentedButton<bool>(
          showSelectedIcon: false,
          style: const ButtonStyle(
            visualDensity: VisualDensity.compact,
            padding: WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 8),
            ),
          ),
          segments: [
            ButtonSegment(value: false, label: Text(l10n.unitServing)),
            ButtonSegment(
              value: true,
              label: const Text('g'),
              enabled: controller.servingGrams != null,
            ),
          ],
          selected: {controller.inGrams},
          onSelectionChanged: (selected) =>
              controller.inGrams = selected.single,
        ),
      ),
    );
  }
}

/// The optional weight of one serving.
class ServingGramsField extends StatelessWidget {
  /// For a form that shows the totals of a meal.
  const ServingGramsField({super.key, required this.controller})
    : values = null;

  /// For a form whose [values] are for one serving. The weight says what they
  /// are for, so changing the known one alone is probably a mistake.
  const ServingGramsField.perServing({
    super.key,
    required this.controller,
    required List<DecimalController> this.values,
  });

  final DecimalController controller;
  final List<DecimalController>? values;

  /// The new weight, when the values still are the ones of the known weight.
  double? get _keptFor {
    final known = controller.filledWith;
    final grams = controller.number;
    if (known == null || known <= 0 || !controller.isEdited) return null;
    if (grams == null || grams <= 0) return null;
    return values!.any((value) => value.isEdited) ? null : grams;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final values = this.values;
    if (values == null) {
      return DecimalField(
        controller: controller,
        label: l10n.servingGramsLabel,
        allowZero: false,
      );
    }
    return ListenableBuilder(
      listenable: Listenable.merge([controller, ...values]),
      builder: (_, _) {
        final keptFor = _keptFor;
        return DecimalField(
          controller: controller,
          label: l10n.valuesForGramsLabel,
          allowZero: false,
          warning: keptFor == null
              ? null
              : l10n.valuesKeptForGrams(formatNutrient(keptFor)),
        );
      },
    );
  }
}
