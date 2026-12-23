import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/meal.dart';
import '../providers/nutrition_provider.dart';
import '../utils/number_input.dart';

/// Calories and macros of whatever a form is about to save.
typedef Nutrients = ({
  double calories,
  double protein,
  double carbs,
  double fat,
});

/// Totals of [items], which hold values per serving.
Nutrients totalOf(Iterable<MealItem> items) => (
  calories: items.fold(0.0, (s, i) => s + i.calories * i.quantity),
  protein: items.fold(0.0, (s, i) => s + i.protein * i.quantity),
  carbs: items.fold(0.0, (s, i) => s + i.carbs * i.quantity),
  fat: items.fold(0.0, (s, i) => s + i.fat * i.quantity),
);

/// Shows what is left of the goals of [day] now, and what will be left once
/// [adding] is saved. Hidden on cheat days.
class RemainingCard extends StatelessWidget {
  const RemainingCard({
    super.key,
    required this.day,
    required this.adding,
    this.editedMealId,
    this.otherItems = const [],
  });

  /// The day the form saves to, not necessarily the selected one.
  final DateTime day;
  final Nutrients adding;

  /// The logged meal being edited. Its stored values do not count as eaten,
  /// because [adding] replaces them.
  final String? editedMealId;

  /// Foods of the same unsaved group; they count as eaten.
  final List<MealItem> otherItems;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final provider = context.watch<NutritionProvider>();
    final log = provider.dailyLogOf(day);
    if (log.isCheatDay) return const SizedBox.shrink();

    final meals = log.meals.where((m) => m.id != editedMealId);
    final others = totalOf(otherItems);
    double left(double goal, double Function(Meal) of, double inGroup) =>
        goal - meals.fold(0.0, (s, m) => s + of(m)) - inGroup;

    final goals = log.goals;
    final rows = [
      (
        label: null,
        now: left(goals.calories, (m) => m.calories, others.calories),
        adding: adding.calories,
      ),
      if (provider.trackProtein)
        (
          label: l10n.protein,
          now: left(goals.protein, (m) => m.protein, others.protein),
          adding: adding.protein,
        ),
      if (provider.trackCarbs)
        (
          label: l10n.carbs,
          now: left(goals.carbs, (m) => m.carbs, others.carbs),
          adding: adding.carbs,
        ),
      if (provider.trackFat)
        (
          label: l10n.fat,
          now: left(goals.fat, (m) => m.fat, others.fat),
          adding: adding.fat,
        ),
    ];

    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _RemainingLine(
              key: const ValueKey('remaining_now'),
              title: l10n.remainingNow,
              amounts: [for (final r in rows) (label: r.label, left: r.now)],
            ),
            const SizedBox(height: 2),
            _RemainingLine(
              key: const ValueKey('remaining_after'),
              title: l10n.remainingAfter,
              amounts: [
                for (final r in rows) (label: r.label, left: r.now - r.adding),
              ],
              emphasized: true,
            ),
          ],
        ),
      ),
    );
  }
}

/// One line of amounts. It wraps instead of overflowing on a narrow screen or
/// with a large font.
class _RemainingLine extends StatelessWidget {
  const _RemainingLine({
    super.key,
    required this.title,
    required this.amounts,
    this.emphasized = false,
  });

  final String title;

  /// Calories have no label, macros are shown with its first letter.
  final List<({String? label, double left})> amounts;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: emphasized ? cs.onSurface : cs.onSurfaceVariant,
      fontWeight: emphasized ? FontWeight.w600 : null,
    );

    Widget amount(String? label, double left) {
      final number = label == null
          ? left.abs().toStringAsFixed(0)
          : formatMacro(left.abs());
      // Judged by the shown number, so that it never says "0 over".
      final over = left < 0 && double.parse(number) > 0;
      final text = label == null
          ? '$number kcal'
          : '${label.substring(0, 1)} $number g';
      return Text(
        over ? l10n.amountOver(text) : text,
        style: over ? style?.copyWith(color: cs.error) : style,
      );
    }

    return Wrap(
      spacing: 10,
      children: [
        Text(title, style: style),
        for (final a in amounts) amount(a.label, a.left),
      ],
    );
  }
}
