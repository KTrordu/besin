import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/cooked_dish.dart';
import '../models/form_draft.dart';
import '../models/meal.dart';
import '../providers/food_library_provider.dart';
import '../providers/nutrition_provider.dart';
import '../utils/number_input.dart';
import '../widgets/dish_amount.dart';
import '../widgets/draft_form.dart';
import '../widgets/meal_time_fields.dart';
import '../widgets/remaining_card.dart';
import '../widgets/save_once.dart';
import '../widgets/weight_field.dart';

/// Shows [EatDishSheet] and logs the result to the selected day, or to the day
/// of [draft].
Future<void> showEatDishSheet(
  BuildContext context,
  CookedDish dish, {
  FormDraft? draft,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => EatDishSheet(dish: dish, draft: draft),
);

enum _Unit { grams, bowls, share }

/// Logs a part of a cooked dish as a group meal, entered in grams, in bowls or
/// as a share of what is left.
class EatDishSheet extends StatefulWidget {
  const EatDishSheet({super.key, required this.dish, this.draft});

  final CookedDish dish;

  /// Continues this draft on its own day instead of the selected one.
  final FormDraft? draft;

  @override
  State<EatDishSheet> createState() => _EatDishSheetState();
}

class _EatDishSheetState extends State<EatDishSheet> with SaveOnce, DraftForm {
  final _grams = WeightController();
  late final QuantityController _bowls;

  /// The chosen share of what is left.
  double? _share;
  late _Unit _unit;
  late MealType _type;
  late TimeOfDay _time;

  /// Whether the type still follows the time: nobody has chosen one yet.
  bool _typeFollowsTime = true;

  /// The day this sheet was opened on.
  late final DateTime _day;

  /// How much of the dish was left when the sheet opened. Not looked up again:
  /// the meal being saved here would count as eaten while the sheet closes.
  late final double _left;

  CookedDish get _dish => widget.dish;

  _Unit get _firstUnit => _dish.weight != null
      ? _Unit.grams
      : _dish.bowls != null
      ? _Unit.bowls
      : _Unit.share;

  @override
  void initState() {
    super.initState();
    final nutrition = context.read<NutritionProvider>();
    _day = widget.draft?.day ?? nutrition.selectedDate;
    _left = nutrition.partLeftOf(_dish.id);
    _time = TimeOfDay.fromDateTime(nutrition.now);
    _type = mealTypeAt(_time);
    _unit = _firstUnit;
    final bowlsLeft = _dish.bowlsOf(_left);
    _bowls = QuantityController(
      quantity: bowlsLeft == null ? null : min(1, bowlsLeft),
    );
    startDraft(
      DraftKind.dishMeal,
      day: _day,
      recordId: _dish.id,
      controllers: [_grams, _bowls],
    );
    for (final c in [_grams, _bowls]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  Map<String, dynamic> captureDraft() => {
    'name': _dish.name,
    'type': _type.name,
    'time': [_time.hour, _time.minute],
    // Looking at the shares without choosing one is not a change.
    'unit': (_unit == _Unit.share && _share == null ? _firstUnit : _unit).name,
    'grams': _grams.toJson(),
    'bowls': _bowls.toJson(),
    'share': _share,
  };

  @override
  void draftEmptied() => _typeFollowsTime = true;

  @override
  void applyDraft(Map<String, dynamic> state) {
    _typeFollowsTime = false;
    _type = MealType.values.byName(state['type'] as String);
    _time = timeFromJson(state['time']);
    _unit = _Unit.values.byName(state['unit'] as String);
    // The number of bowls may have been removed since.
    if (!_isKnown(_unit)) _unit = _firstUnit;
    _grams.restore(state['grams'], context.read<FoodLibraryProvider>().vessels);
    _bowls.restore(state['bowls']);
    _share = (state['share'] as num?)?.toDouble();
  }

  @override
  void dispose() {
    _grams.dispose();
    _bowls.dispose();
    super.dispose();
  }

  bool _isKnown(_Unit unit) => switch (unit) {
    _Unit.grams => _dish.weight != null,
    _Unit.bowls => _dish.bowls != null,
    _Unit.share => true,
  };

  /// What was entered, as a part of the whole dish. Null while it is nothing.
  double? get _entered {
    switch (_unit) {
      case _Unit.grams:
        final grams = _grams.net;
        if (grams == null) return null;
        // Half of the last digit that is shown as left.
        return _orAllLeft(_dish.partOfGrams(grams)!, _dish.partOfGrams(0.5)!);
      case _Unit.bowls:
        final bowls = _bowls.usable;
        if (bowls == null) return null;
        return _orAllLeft(bowls / _dish.bowls!, 0.005 / _dish.bowls!);
      case _Unit.share:
        final share = _share;
        return share == null ? null : _left * share;
    }
  }

  /// Entering what is shown as left means all of it: no crumb stays behind
  /// because of the rounding. Never more than 1% of what is left.
  double _orAllLeft(double part, double rounding) =>
      (part - _left).abs() <= min(rounding, _left * 0.01) ? _left : part;

  bool get _isTooMuch => (_entered ?? 0) > _left;

  Future<void> _add() async {
    final l10n = AppLocalizations.of(context)!;
    if (_isTooMuch) {
      final takesAll = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(
            l10n.addAllLeftBody(dishAmountLabel(l10n, _dish, _left)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.addAllLeft),
            ),
          ],
        ),
      );
      if (takesAll != true || !mounted) return;
    }
    await saveOnce(() => _saveMeal(min(_entered!, _left)));
  }

  Future<void> _saveMeal(double part) async {
    final now = DateTime.now();
    final meal = Meal.fromItems(
      id: draftNewId,
      name: _dish.name,
      items: _dish.itemsOf(
        part,
        idPrefix: 'item_${now.millisecondsSinceEpoch}',
      ),
      timestamp: now,
      mealTime: _time,
      mealType: _type,
      cooked: (dishId: _dish.id, part: part),
    );
    await context.read<NutritionProvider>().addMeal(meal, day: _day);
    await finishDraft();
    if (mounted) Navigator.pop(context);
  }

  Widget _buildAmount() {
    final l10n = AppLocalizations.of(context)!;
    final tooMuch = _isTooMuch
        ? l10n.moreThanLeft(dishAmountLabel(l10n, _dish, _left))
        : null;
    return switch (_unit) {
      _Unit.grams => WeightField(
        controller: _grams,
        errorText: tooMuch,
        hasDifference: true,
      ),
      _Unit.bowls => TextField(
        controller: _bowls,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: l10n.bowlsEaten,
          errorText: _bowls.text.trim().isNotEmpty && _bowls.usable == null
              ? l10n.invalidValue
              : tooMuch,
          errorMaxLines: 3,
          border: const OutlineInputBorder(),
        ),
      ),
      _Unit.share => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.shareOfLeft),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (label, share) in [
                ('1/4', 0.25),
                ('1/2', 0.5),
                (l10n.wholeRecipe, 1.0),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: _share == share,
                  onSelected: (_) => setState(() => _share = share),
                ),
            ],
          ),
        ],
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hintStyle = textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final part = _entered;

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
                  adding: totalOf(_dish.itemsOf(part ?? 0, idPrefix: '')),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(16),
                    children: [
                      buildDraftBanner(),
                      Text(_dish.name, style: textTheme.titleLarge),
                      const SizedBox(height: 4),
                      Text(
                        l10n.leftInPot(dishAmountLabel(l10n, _dish, _left)),
                        style: hintStyle,
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final (unit, label) in [
                            (_Unit.grams, l10n.byGrams),
                            (_Unit.bowls, l10n.byBowls),
                            (_Unit.share, l10n.byShare),
                          ])
                            ChoiceChip(
                              label: Text(label),
                              selected: _unit == unit,
                              onSelected: _isKnown(unit)
                                  ? (_) => setState(() => _unit = unit)
                                  : null,
                            ),
                        ],
                      ),
                      if (!_isKnown(_Unit.grams)) ...[
                        const SizedBox(height: 8),
                        Text(l10n.gramsNeedWeight, style: hintStyle),
                      ],
                      if (!_isKnown(_Unit.bowls)) ...[
                        const SizedBox(height: 8),
                        Text(l10n.bowlsNeedCount, style: hintStyle),
                      ],
                      const SizedBox(height: 16),
                      _buildAmount(),
                      if (part != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          dishAmountLabel(l10n, _dish, part),
                          style: textTheme.titleMedium,
                        ),
                      ],
                      const SizedBox(height: 16),
                      MealTimeFields(
                        type: _type,
                        time: _time,
                        onType: (type) => setState(() {
                          _type = type;
                          _typeFollowsTime = false;
                        }),
                        onTime: (time) => setState(() {
                          _time = time;
                          if (_typeFollowsTime) _type = mealTypeAt(time);
                        }),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: part == null || _left <= 0 ? null : _add,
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
