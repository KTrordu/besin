import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_l10n_ext.dart';
import '../l10n/app_localizations.dart';
import '../models/form_draft.dart';
import '../models/meal.dart';
import '../models/recipe.dart';
import '../providers/nutrition_provider.dart';
import '../utils/number_input.dart';
import '../utils/totals_scaler.dart';
import '../widgets/draft_form.dart';
import '../widgets/quantity_field.dart';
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
  late final List<QuantityController> _qtyCtrls;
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
    _qtyCtrls = [
      for (final ing in widget.recipe.ingredients)
        QuantityController(
          quantity: ing.quantity,
          servingGrams: ing.servingGrams,
        ),
    ];
    // The recipe holds the quantities of the whole.
    _eatenCtrl = QuantityController(quantity: _whole);
    _scaler = TotalsScaler(_eatenCtrl, enabled: true)..addFields(_qtyCtrls);
    _eatenCtrl.number = 1;
    startDraft(
      DraftKind.recipeMeal,
      day: _day,
      recordId: widget.recipe.id,
      controllers: [_eatenCtrl, ..._qtyCtrls],
    );
    for (final c in [_eatenCtrl, ..._qtyCtrls]) {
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
    'quantities': {
      for (final (i, ing) in widget.recipe.ingredients.indexed)
        ing.id: _qtyCtrls[i].toJson(),
    },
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
    final quantities = state['quantities'] as Map<String, dynamic>;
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
      for (final (i, ing) in widget.recipe.ingredients.indexed) {
        final quantity = quantities[ing.id];
        if (quantity == null) continue;
        _qtyCtrls[i]
          ..restore(quantity)
          ..changeServing(ing.servingGrams);
      }
    }, quantity: eaten);
  }

  @override
  void dispose() {
    for (final c in [_eatenCtrl, ..._qtyCtrls]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Quantity of ingredient [i]; 0 leaves it out, and so does an empty field.
  double _qtyAt(int i) => _qtyErrorAt(i) ? 0 : _qtyCtrls[i].number ?? 0;

  bool _qtyErrorAt(int i) {
    final ctrl = _qtyCtrls[i];
    return ctrl.text.trim().isNotEmpty && (ctrl.number ?? -1) < 0;
  }

  bool get _hasQtyError =>
      List.generate(_qtyCtrls.length, _qtyErrorAt).contains(true);

  /// Whether at least one ingredient would be in the meal.
  bool get _hasItems =>
      List.generate(_qtyCtrls.length, _qtyAt).any((qty) => qty > 0);

  double get _totalCalories {
    var sum = 0.0;
    for (var i = 0; i < widget.recipe.ingredients.length; i++) {
      sum += widget.recipe.ingredients[i].calories * _qtyAt(i);
    }
    return sum;
  }

  double get _totalProtein {
    var sum = 0.0;
    for (var i = 0; i < widget.recipe.ingredients.length; i++) {
      sum += widget.recipe.ingredients[i].protein * _qtyAt(i);
    }
    return sum;
  }

  double get _totalCarbs {
    var sum = 0.0;
    for (var i = 0; i < widget.recipe.ingredients.length; i++) {
      sum += widget.recipe.ingredients[i].carbs * _qtyAt(i);
    }
    return sum;
  }

  double get _totalFat {
    var sum = 0.0;
    for (var i = 0; i < widget.recipe.ingredients.length; i++) {
      sum += widget.recipe.ingredients[i].fat * _qtyAt(i);
    }
    return sum;
  }

  Future<void> _log() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final items = <MealItem>[];
    for (var i = 0; i < widget.recipe.ingredients.length; i++) {
      final qty = _qtyAt(i);
      if (qty <= 0) continue;
      items.add(
        widget.recipe.ingredients[i].toItem(
          id: 'item_${now}_$i',
          quantity: qty,
        ),
      );
    }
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

  Widget _buildQuantity(int i) {
    final l10n = AppLocalizations.of(context)!;
    final ctrl = _qtyCtrls[i];
    return SizedBox(
      width: 104,
      child: TextField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textAlign: TextAlign.center,
        decoration: InputDecoration(
          labelText: ctrl.inGrams ? l10n.amountG : l10n.quantityLabel,
          errorText: _qtyErrorAt(i) ? l10n.invalidNumber : null,
          errorMaxLines: 3,
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 10,
          ),
          isDense: true,
        ),
      ),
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
                RemainingCard(
                  day: _day,
                  adding: (
                    calories: _totalCalories,
                    protein: _totalProtein,
                    carbs: _totalCarbs,
                    fat: _totalFat,
                  ),
                ),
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
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: MealType.values.map((type) {
                          return FilterChip(
                            label: Text(type.l10nName(l10n)),
                            selected: _selectedType == type,
                            onSelected: (_) => setState(() {
                              _selectedType = type;
                              _typeFollowsTime = false;
                            }),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      Card(
                        margin: EdgeInsets.zero,
                        child: ListTile(
                          contentPadding: const EdgeInsets.fromLTRB(
                            16,
                            2,
                            16,
                            2,
                          ),
                          leading: Icon(
                            Icons.access_time_outlined,
                            color: cs.onSurfaceVariant,
                          ),
                          title: Text(l10n.mealTime),
                          trailing: Text(
                            '${_mealTime.hour.toString().padLeft(2, '0')}:${_mealTime.minute.toString().padLeft(2, '0')}',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: cs.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          onTap: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: _mealTime,
                              helpText: l10n.selectTime,
                            );
                            if (picked == null || !mounted) return;
                            setState(() {
                              _mealTime = picked;
                              if (_typeFollowsTime) {
                                _selectedType = mealTypeAt(picked);
                              }
                            });
                          },
                        ),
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
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(recipe.ingredients[i].name),
                                        Text(
                                          '${(recipe.ingredients[i].calories * _qtyAt(i)).toStringAsFixed(0)} kcal',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: cs.onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  _buildQuantity(i),
                                ],
                              ),
                              if (_qtyCtrls[i].servingGrams != null)
                                UnitSelector(controller: _qtyCtrls[i]),
                            ],
                          ),
                        ),
                      const SizedBox(height: 8),
                      Card(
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
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(color: cs.onPrimaryContainer),
                              ),
                              Text(
                                '${_totalCalories.toStringAsFixed(0)} kcal'
                                ' · ${l10n.protein.substring(0, 1)} ${formatMacro(_totalProtein)}'
                                ' · ${l10n.carbs.substring(0, 1)} ${formatMacro(_totalCarbs)}'
                                ' · ${l10n.fat.substring(0, 1)} ${formatMacro(_totalFat)}',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: cs.onPrimaryContainer,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed:
                            _eatenCtrl.usable == null ||
                                !_hasItems ||
                                _hasQtyError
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
