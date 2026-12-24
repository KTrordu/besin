import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/form_draft.dart';
import '../models/meal.dart';
import '../models/recipe.dart';
import '../providers/nutrition_provider.dart';
import '../utils/number_input.dart';
import '../utils/totals_scaler.dart';
import '../widgets/draft_form.dart';
import '../widgets/ingredient_amounts.dart';
import '../widgets/meal_time_fields.dart';
import '../widgets/remaining_card.dart';
import '../widgets/save_once.dart';

/// Shows [UseRecipeSheet] and logs the result to the selected day, or to the
/// day of [draft].
Future<void> showUseRecipeSheet(
  BuildContext context,
  Recipe recipe, {
  FormDraft? draft,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => UseRecipeSheet(recipe: recipe, draft: draft),
  );
}

/// Logs a recipe as a single group meal. How much of it was eaten scales every
/// ingredient, and each of them can be adjusted too; totals update live.
class UseRecipeSheet extends StatefulWidget {
  const UseRecipeSheet({super.key, required this.recipe, this.draft});

  final Recipe recipe;

  /// Continues this draft on its own day instead of the selected one.
  final FormDraft? draft;

  /// The recipe as it was when [draft] was written, for when it has been
  /// deleted since. Null when it cannot be read.
  static Recipe? recipeOf(FormDraft draft) {
    try {
      return Recipe.fromJson(draft.state['recipe'] as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  State<UseRecipeSheet> createState() => _UseRecipeSheetState();
}

class _UseRecipeSheetState extends State<UseRecipeSheet>
    with SaveOnce, DraftForm {
  /// How much was eaten: in servings if the recipe says how many it makes,
  /// otherwise as a multiple of the whole recipe.
  late final QuantityController _eatenCtrl;

  /// Keeps the ingredients in step with [_eatenCtrl].
  late final TotalsScaler _scaler;
  late final IngredientAmounts _amounts;
  late MealType _selectedType;
  late TimeOfDay _mealTime;

  /// Whether the type still follows the time: nobody has chosen one yet.
  bool _typeFollowsTime = true;

  /// The day this sheet was opened on.
  late final DateTime _day;

  /// What [_eatenCtrl] says when the whole recipe was eaten.
  double get _whole => widget.recipe.servings ?? 1;

  @override
  void initState() {
    super.initState();
    final nutrition = context.read<NutritionProvider>();
    _day = widget.draft?.day ?? nutrition.selectedDate;
    _mealTime = TimeOfDay.fromDateTime(nutrition.now);
    _selectedType = mealTypeAt(_mealTime);
    _amounts = IngredientAmounts(widget.recipe.ingredients);
    // The recipe holds the quantities of the whole.
    _eatenCtrl = QuantityController(quantity: _whole);
    _scaler = TotalsScaler(_eatenCtrl, enabled: true)
      ..addFields(_amounts.controllers);
    _eatenCtrl.number = 1;
    startDraft(
      DraftKind.recipeMeal,
      day: _day,
      recordId: widget.recipe.id,
      controllers: [_eatenCtrl, ..._amounts.controllers],
    );
    for (final c in [_eatenCtrl, ..._amounts.controllers]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  Map<String, dynamic> captureDraft() => {
    'name': widget.recipe.name,
    'recipe': widget.recipe.toJson(),
    'type': _selectedType.name,
    'time': [_mealTime.hour, _mealTime.minute],
    'eaten': _eatenCtrl.toJson(),
    // What the quantities are for, even while the field is empty.
    'eatenApplied': _scaler.appliedQuantity,
    'quantities': _amounts.toJson(),
  };

  @override
  void draftEmptied() => _typeFollowsTime = true;

  // By ingredient, because the recipe may have been edited since. New
  // ingredients get the part of the recipe that was eaten.
  @override
  void applyDraft(Map<String, dynamic> state) {
    _typeFollowsTime = false;
    _selectedType = MealType.values.byName(state['type'] as String);
    _mealTime = timeFromJson(state['time']);
    // Drafts written before the amount existed are for the whole recipe.
    final applied = (state['eatenApplied'] as num?)?.toDouble();
    final wholeThen = applied == null
        ? _whole
        : Recipe.fromJson(state['recipe'] as Map<String, dynamic>).servings ??
              1;
    final isSameWhole = wholeThen == _whole;
    // The same part of the recipe, should it make more or fewer servings now.
    final eaten = applied == null
        ? _whole
        : isSameWhole
        ? applied
        : applied / wholeThen * _whole;
    _eatenCtrl.number = eaten;
    _scaler.refill(() {
      if (applied != null && isSameWhole) _eatenCtrl.restore(state['eaten']);
      _amounts.restore(state['quantities']);
    }, quantity: eaten);
  }

  @override
  void dispose() {
    _eatenCtrl.dispose();
    _amounts.dispose();
    super.dispose();
  }

  Future<void> _log() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final items = [
      for (final (i, (ing, quantity)) in _amounts.used.indexed)
        ing.toItem(id: 'item_${now}_$i', quantity: quantity),
    ];
    if (items.isEmpty) return;

    final meal = Meal.fromItems(
      id: draftNewId,
      name: widget.recipe.name,
      items: items,
      timestamp: DateTime.now(),
      mealTime: _mealTime,
      mealType: _selectedType,
    );
    await context.read<NutritionProvider>().addMeal(meal, day: _day);
    await finishDraft();
    if (mounted) Navigator.pop(context);
  }

  Widget _buildEaten() {
    final l10n = AppLocalizations.of(context)!;
    final servings = widget.recipe.servings;
    final eaten = _eatenCtrl.usable;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _eatenCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: l10n.eatenAmount,
            helperText: servings == null
                ? l10n.eatenOfRecipe
                : l10n.eatenInServings(formatQuantity(servings)),
            helperMaxLines: 3,
            // An empty field is being retyped; the button is off meanwhile.
            errorText: eaten == null && _eatenCtrl.text.trim().isNotEmpty
                ? l10n.invalidValue
                : null,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, part) in [
              ('1/4', 0.25),
              ('1/2', 0.5),
              (l10n.wholeRecipe, 1.0),
            ])
              ChoiceChip(
                label: Text(label),
                selected: eaten == _whole * part,
                onSelected: (_) => _eatenCtrl.number = _whole * part,
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final recipe = widget.recipe;

    return draftScope(
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.85,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Below the rounded corners of the sheet.
                const SizedBox(height: 16),
                RemainingCard(day: _day, adding: _amounts.total),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(16),
                    children: [
                      buildDraftBanner(),
                      Row(
                        children: [
                          Icon(Icons.menu_book_outlined, color: cs.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              recipe.name,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.useRecipe,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildEaten(),
                      const SizedBox(height: 16),
                      MealTimeFields(
                        type: _selectedType,
                        time: _mealTime,
                        onType: (type) => setState(() {
                          _selectedType = type;
                          _typeFollowsTime = false;
                        }),
                        onTime: (time) => setState(() {
                          _mealTime = time;
                          if (_typeFollowsTime) {
                            _selectedType = mealTypeAt(time);
                          }
                        }),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.ingredients,
                        style: Theme.of(
                          context,
                        ).textTheme.titleSmall?.copyWith(color: cs.primary),
                      ),
                      const SizedBox(height: 8),
                      for (var i = 0; i < recipe.ingredients.length; i++)
                        IngredientAmountRow(amounts: _amounts, index: i),
                      const SizedBox(height: 8),
                      TotalCard(total: _amounts.total),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed:
                            _eatenCtrl.usable == null || !_amounts.canBeSaved
                            ? null
                            : () => saveOnce(_log),
                        icon: const Icon(Icons.add),
                        label: Text(l10n.logRecipe),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
