import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/nutrition_provider.dart';
import '../providers/workout_provider.dart';
import '../utils/days.dart';
import '../utils/number_input.dart';
import '../utils/week_summary.dart';
import 'field_row.dart';

/// A week next to the one before it, starting with the current week. The
/// arrows go through the earlier weeks.
class WeekSummaryCard extends StatefulWidget {
  const WeekSummaryCard({super.key});

  @override
  State<WeekSummaryCard> createState() => _WeekSummaryCardState();
}

class _WeekSummaryCardState extends State<WeekSummaryCard> {
  int _weeksBack = 0;

  static const _none = '–';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final nutrition = context.watch<NutritionProvider>();
    final workout = context.watch<WorkoutProvider>();
    final today = nutrition.today;
    final thisWeek = mondayOf(today);
    final start = addDays(thisWeek, -7 * _weeksBack);
    final startBefore = addDays(start, -7);

    WeekSummary summaryOf(DateTime monday) => WeekSummary.of(
      monday,
      today: today,
      logOf: nutrition.dailyLogOf,
      isSuccessful: nutrition.isDaySuccessful,
      hasExercises: (day) => workout.entriesFor(day).isNotEmpty,
      weightLogs: nutrition.weightLogs,
    );
    final weeks = [summaryOf(start), summaryOf(startBefore)];

    final firstDay = [
      nutrition.allDailyLogs.firstOrNull?.date,
      nutrition.weightLogs.firstOrNull?.date,
      workout.firstDay,
    ].nonNulls.fold(today, (a, b) => b.isBefore(a) ? b : a);

    String amount(double? value, String unit, {int decimals = 0}) =>
        value == null ? _none : '${value.toStringAsFixed(decimals)} $unit';
    String change(double? kg) {
      if (kg == null) return _none;
      final text = formatMacro(kg.abs());
      return '${text == '0' ? '' : (kg > 0 ? '+' : '-')}$text kg';
    }

    final rows = <(String, String Function(WeekSummary))>[
      (l10n.avgDailyCalories, (w) => amount(w.calories, 'kcal')),
      if (nutrition.trackProtein)
        (l10n.avgDailyProtein, (w) => amount(w.protein, 'g')),
      if (nutrition.trackCarbs)
        (l10n.avgDailyCarbs, (w) => amount(w.carbs, 'g')),
      if (nutrition.trackFat) (l10n.avgDailyFat, (w) => amount(w.fat, 'g')),
      (l10n.weekAvgWater, (w) => amount(w.waterMl, 'ml')),
      (l10n.daysMetGoal, (w) => l10n.daysCount(w.goalDays)),
      (l10n.weekWeightChange, (w) => change(w.weightChangeKg)),
      if (nutrition.enableWorkoutTracking)
        (l10n.weekWorkoutDays, (w) => l10n.daysCount(w.workoutDays)),
      (l10n.weekAveragedDays, (w) => l10n.daysCount(w.averagedDays)),
    ];

    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final strong = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.bold,
    );

    Widget line(Widget? label, Widget value, Widget valueBefore) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final besides = constraints.maxWidth >= widthForFont(context, 260);
          final values = Row(
            children: [
              if (besides) Expanded(flex: 5, child: label ?? const SizedBox()),
              const SizedBox(width: 8),
              Expanded(flex: 4, child: value),
              const SizedBox(width: 8),
              Expanded(flex: 4, child: valueBefore),
            ],
          );
          // Too narrow for three columns: the label goes above the values.
          return besides || label == null
              ? values
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [label, values],
                );
        },
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  tooltip: l10n.weekEarlier,
                  onPressed: startBefore.isAfter(firstDay)
                      ? () => setState(() => _weeksBack++)
                      : null,
                ),
                Expanded(
                  child: Text(
                    _range(start, l10n),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  tooltip: l10n.weekLater,
                  onPressed: _weeksBack > 0
                      ? () => setState(() => _weeksBack--)
                      : null,
                ),
              ],
            ),
            line(
              null,
              Text(
                _weeksBack == 0 ? l10n.thisWeek : _range(start, l10n),
                textAlign: TextAlign.end,
                style: muted,
              ),
              Text(
                _weeksBack == 0 ? l10n.lastWeek : _range(startBefore, l10n),
                textAlign: TextAlign.end,
                style: muted,
              ),
            ),
            const Divider(height: 8),
            for (final (label, value) in rows)
              line(
                Text(label, style: theme.textTheme.bodySmall),
                Text(value(weeks[0]), textAlign: TextAlign.end, style: strong),
                Text(value(weeks[1]), textAlign: TextAlign.end, style: muted),
              ),
            const SizedBox(height: 8),
            Text(l10n.weekSummaryNote, style: muted),
          ],
        ),
      ),
    );
  }

  static String _range(DateTime monday, AppLocalizations l10n) {
    final format = DateFormat.MMMd(l10n.localeName);
    return '${format.format(monday)} – ${format.format(addDays(monday, 6))}';
  }
}
