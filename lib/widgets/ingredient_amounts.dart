import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../models/recipe.dart';
import '../utils/number_input.dart';
import 'quantity_field.dart';
import 'remaining_card.dart';
import 'scale_difference.dart';

/// The amounts of a recipe's ingredients while a form lets the user change
/// them. The recipe itself stays as it is.
class IngredientAmounts {
  IngredientAmounts(this.ingredients)
    : controllers = [
        for (final ing in ingredients)
          QuantityController(
            quantity: ing.quantity,
            servingGrams: ing.servingGrams,
          ),
      ];

  final List<RecipeIngredient> ingredients;
  final List<QuantityController> controllers;

  /// Quantity of ingredient [i]; 0 leaves it out, and so does an empty field.
  double at(int i) => isWrongAt(i) ? 0 : controllers[i].number ?? 0;

  bool isWrongAt(int i) {
    final ctrl = controllers[i];
    return ctrl.text.trim().isNotEmpty && (ctrl.number ?? -1) < 0;
  }

  bool get _hasError =>
      List.generate(controllers.length, isWrongAt).contains(true);

  /// The ingredients that are not left out.
  List<(RecipeIngredient, double)> get used => [
    for (final (i, ing) in ingredients.indexed)
      if (at(i) > 0) (ing, at(i)),
  ];

  bool get canBeSaved => !_hasError && used.isNotEmpty;

  Nutrients get total => totalOf([
    for (final (ing, quantity) in used) ing.toItem(quantity: quantity),
  ]);

  Map<String, dynamic> toJson() => {
    for (final (i, ing) in ingredients.indexed) ing.id: controllers[i].toJson(),
  };

  /// By ingredient, because the recipe may have been edited since [json] was
  /// written. New ingredients keep their amount.
  void restore(Object? json) {
    final quantities = json as Map<String, dynamic>;
    for (final (i, ing) in ingredients.indexed) {
      final quantity = quantities[ing.id];
      if (quantity == null) continue;
      controllers[i]
        ..restore(quantity)
        ..changeServing(ing.servingGrams);
    }
  }

  void dispose() {
    for (final c in controllers) {
      c.dispose();
    }
  }
}

/// Name, calories and amount of the ingredient at [index]. Rebuild it whenever
/// the amounts change.
class IngredientAmountRow extends StatelessWidget {
  const IngredientAmountRow({
    super.key,
    required this.amounts,
    required this.index,
  });

  final IngredientAmounts amounts;
  final int index;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final ing = amounts.ingredients[index];
    final ctrl = amounts.controllers[index];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ing.name),
                    Text(
                      '${(ing.calories * amounts.at(index)).toStringAsFixed(0)} kcal',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 104,
                child: TextField(
                  controller: ctrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    labelText: ctrl.inGrams ? l10n.amountG : l10n.quantityLabel,
                    errorText: amounts.isWrongAt(index)
                        ? l10n.invalidNumber
                        : null,
                    errorMaxLines: 3,
                    border: const OutlineInputBorder(),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          if (ctrl.servingGrams != null)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (ctrl.inGrams) ScaleDifferenceButton(onGrams: ctrl.setGrams),
                Flexible(child: UnitSelector(controller: ctrl)),
              ],
            ),
        ],
      ),
    );
  }
}

/// Calories and macros of everything in a form.
class TotalCard extends StatelessWidget {
  const TotalCard({super.key, required this.total});

  final Nutrients total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: cs.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(
              l10n.recipeTotal,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(color: cs.onPrimaryContainer),
            ),
            Text(
              '${total.calories.toStringAsFixed(0)} kcal'
              ' · ${l10n.protein.substring(0, 1)} ${formatMacro(total.protein)}'
              ' · ${l10n.carbs.substring(0, 1)} ${formatMacro(total.carbs)}'
              ' · ${l10n.fat.substring(0, 1)} ${formatMacro(total.fat)}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: cs.onPrimaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
