import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../l10n/app_l10n_ext.dart';
import '../l10n/app_localizations.dart';
import '../models/daily_log.dart';
import '../models/weight_log.dart';
import '../providers/nutrition_provider.dart';
import '../theme/app_colors.dart';
import '../utils/days.dart';
import '../utils/number_input.dart';
import '../utils/weight_trend.dart';
import '../widgets/field_row.dart';
import '../widgets/week_summary_card.dart';

// ── Selector shouldRebuild helpers ────────────────
// Each returns true only when its relevant fields changed, so widgets that
// don't care about e.g. waterIntake won't rebuild when water is updated.

bool _calorieSectionChanged(List<DailyLog> a, List<DailyLog> b) {
  if (a.length != b.length) return true;
  for (var i = 0; i < a.length; i++) {
    if (a[i].date != b[i].date ||
        a[i].totalCalories != b[i].totalCalories ||
        a[i].goals.calories != b[i].goals.calories) {
      return true;
    }
  }
  return false;
}

bool _macroSectionChanged(List<DailyLog> a, List<DailyLog> b) {
  if (a.length != b.length) return true;
  for (var i = 0; i < a.length; i++) {
    if (a[i].date != b[i].date ||
        a[i].totalCalories != b[i].totalCalories ||
        a[i].totalProtein != b[i].totalProtein ||
        a[i].totalCarbs != b[i].totalCarbs ||
        a[i].totalFat != b[i].totalFat ||
        a[i].isCheatDay != b[i].isCheatDay ||
        a[i].meals.length != b[i].meals.length) {
      return true;
    }
  }
  return false;
}

bool _workoutSectionChanged(
  Map<WorkoutType, List<DailyLog>> a,
  Map<WorkoutType, List<DailyLog>> b,
) {
  if (a.length != b.length) return true;
  for (final type in a.keys) {
    final al = a[type], bl = b[type];
    if (bl == null) return true;
    if (al!.length != bl.length) return true;
    for (var i = 0; i < al.length; i++) {
      if (al[i].goals != bl[i].goals ||
          al[i].totalCalories != bl[i].totalCalories ||
          al[i].totalProtein != bl[i].totalProtein ||
          al[i].totalCarbs != bl[i].totalCarbs ||
          al[i].totalFat != bl[i].totalFat) {
        return true;
      }
    }
  }
  return false;
}

bool _waterSectionChanged(List<DailyLog> a, List<DailyLog> b) {
  if (a.length != b.length) return true;
  for (var i = 0; i < a.length; i++) {
    if (a[i].waterIntake != b[i].waterIntake) return true;
  }
  return false;
}

bool _currentDayChanged(DailyLog a, DailyLog b) =>
    a.totalProtein != b.totalProtein ||
    a.totalCarbs != b.totalCarbs ||
    a.totalFat != b.totalFat;

// ──────────────────────────────────────────────────
// StatsScreen — individual Selectors per section so
// unrelated sections skip rebuilds (O-3)
// ──────────────────────────────────────────────────

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(title: Text(l10n.statsTitle), centerTitle: false),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── This week next to the last one ───────────
                  _SectionTitle(
                    title: l10n.weekSummary,
                    icon: Icons.date_range_outlined,
                  ),
                  const SizedBox(height: 12),
                  const WeekSummaryCard(),
                  const SizedBox(height: 24),

                  // ── Calorie bar chart (14 days) ──────────────
                  _SectionTitle(
                    title: l10n.calorieHistory,
                    icon: Icons.bar_chart,
                  ),
                  const SizedBox(height: 12),
                  Selector<NutritionProvider, List<DailyLog>>(
                    selector: (_, p) => p.getChartLogs(14),
                    shouldRebuild: _calorieSectionChanged,
                    builder: (_, logs, _) => _CalorieBarChart(logs: logs),
                  ),
                  const SizedBox(height: 24),

                  // ── Macro bar chart (7 days) ─────────────────
                  _SectionTitle(
                    title: l10n.macroHistory,
                    icon: Icons.pie_chart_outline,
                  ),
                  const SizedBox(height: 12),
                  Selector<NutritionProvider, List<DailyLog>>(
                    selector: (_, p) => p.getChartLogs(7),
                    shouldRebuild: _macroSectionChanged,
                    builder: (_, logs, _) => _MacroBarChart(logs: logs),
                  ),
                  const SizedBox(height: 24),

                  // ── Macro pie chart (today) ──────────────────
                  _SectionTitle(
                    title: l10n.macroPie,
                    icon: Icons.donut_large_outlined,
                  ),
                  const SizedBox(height: 12),
                  Selector<NutritionProvider, DailyLog>(
                    selector: (_, p) => p.currentDailyLog,
                    shouldRebuild: _currentDayChanged,
                    builder: (_, log, _) => _MacroPieChart(log: log),
                  ),
                  const SizedBox(height: 24),

                  // ── Weight tracking ──────────────────────────
                  _SectionTitle(
                    title: l10n.weightTracking,
                    icon: Icons.show_chart,
                  ),
                  const SizedBox(height: 12),
                  Selector<NutritionProvider, List<WeightLog>>(
                    selector: (_, p) => p.weightLogs.toList(),
                    shouldRebuild: (a, b) => !listEquals(a, b),
                    builder: (ctx, weightLogs, _) {
                      final l = AppLocalizations.of(ctx)!;
                      if (weightLogs.length < 2) {
                        return _EmptyChartPlaceholder(
                          message: weightLogs.isEmpty
                              ? l.noWeightData
                              : l.weightDataInsufficient,
                        );
                      }
                      return _WeightLineChart(logs: weightLogs);
                    },
                  ),
                  const SizedBox(height: 24),

                  // ── Workout correlation (30 days) ────────────
                  _SectionTitle(
                    title: l10n.workoutCorrelation,
                    icon: Icons.analytics_outlined,
                  ),
                  const SizedBox(height: 12),
                  Selector<NutritionProvider, Map<WorkoutType, List<DailyLog>>>(
                    selector: (_, p) => p.getLogsByWorkoutType(30),
                    shouldRebuild: _workoutSectionChanged,
                    builder: (_, logsByType, _) =>
                        _WorkoutCorrelationCard(logsByType: logsByType),
                  ),
                  const SizedBox(height: 24),

                  // ── Water stats (30 days) ────────────────────
                  _SectionTitle(
                    title: l10n.waterStats,
                    icon: Icons.water_drop_outlined,
                  ),
                  const SizedBox(height: 12),
                  Selector<NutritionProvider, (List<DailyLog>, int)>(
                    selector: (_, p) => (p.getRecentLogs(30), p.waterGoalMl),
                    shouldRebuild: (a, b) =>
                        a.$2 != b.$2 || _waterSectionChanged(a.$1, b.$1),
                    builder: (_, data, _) =>
                        _WaterStatsCard(logs: data.$1, goalMl: data.$2),
                  ),
                  const SizedBox(height: 24),

                  // ── General overview (30 days) ───────────────
                  _SectionTitle(
                    title: l10n.generalOverview,
                    icon: Icons.summarize_outlined,
                  ),
                  const SizedBox(height: 12),
                  Selector<NutritionProvider, List<DailyLog>>(
                    selector: (_, p) => p.getRecentLogs(30),
                    shouldRebuild: _macroSectionChanged,
                    builder: (_, logs, _) => _GeneralOverviewCard(logs: logs),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────
// Section Title
// ──────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
      ],
    );
  }
}

// ──────────────────────────────────────────────────
// Empty Placeholder
// ──────────────────────────────────────────────────

class _EmptyChartPlaceholder extends StatelessWidget {
  const _EmptyChartPlaceholder({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: SizedBox(
        height: 160,
        child: Center(
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────
// Calorie Bar Chart (14 days)
// ──────────────────────────────────────────────────

/// The top of an axis gets a label of its own, which can cover the last one on
/// a grid line.
bool _isBesidesGrid(double value, TitleMeta meta) =>
    value == meta.max && value % meta.appliedInterval > 0.001;

/// One in how many of [count] dates (dd/MM, size 9) fits below a chart. A date
/// is about 3 times as wide as its font size; small fonts grow the most.
int _dateStep(TitleMeta meta, int count, TextScaler scaler) =>
    (scaler.scale(9) * 3.1 * count / meta.parentAxisSize).ceil();

class _CalorieBarChart extends StatelessWidget {
  const _CalorieBarChart({required this.logs});

  final List<DailyLog> logs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final scaler = MediaQuery.textScalerOf(context);

    // D-9: guard against zero maxY when all goal values are 0
    final highest = logs.fold<double>(
      0,
      (m, l) => max(m, max(l.goals.calories * 1.3, l.totalCalories * 1.1)),
    );
    final maxY = highest < 1 ? 500.0 : highest;
    final gridStep = maxY > 5000 ? 1000.0 : 500.0;

    final groups = logs.asMap().entries.map((e) {
      final log = e.value;
      final consumed = log.isCheatDay ? 0.0 : log.totalCalories;
      final goal = log.goals.calories;
      final overGoal = consumed > goal;
      final barColor = overGoal ? cs.error : cs.primary;
      return BarChartGroupData(
        x: e.key,
        barRods: [
          BarChartRodData(
            toY: consumed,
            width: 14,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
            gradient: LinearGradient(
              colors: [barColor, barColor.withAlpha(180)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: goal,
              color: cs.surfaceContainerHighest,
            ),
          ),
        ],
      );
    }).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
        child: SizedBox(
          height: 200,
          child: BarChart(
            BarChartData(
              maxY: maxY,
              barGroups: groups,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: gridStep,
                getDrawingHorizontalLine: (v) =>
                    FlLine(color: cs.outlineVariant, strokeWidth: 0.5),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: scaler.scale(42),
                    interval: gridStep,
                    getTitlesWidget: (v, meta) => _isBesidesGrid(v, meta)
                        ? const SizedBox()
                        : Text(
                            v.toInt().toString(),
                            style: TextStyle(
                              fontSize: 10,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: scaler.scale(28),
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= logs.length) {
                        return const SizedBox();
                      }
                      final step = max(2, _dateStep(meta, logs.length, scaler));
                      if (idx % step != 0) return const SizedBox();
                      final isCheat = logs[idx].isCheatDay;
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          DateFormat('dd/MM').format(logs[idx].date),
                          style: TextStyle(
                            fontSize: 9,
                            color: isCheat
                                ? kStreakGold.withAlpha(180)
                                : cs.onSurfaceVariant,
                            fontStyle: isCheat
                                ? FontStyle.italic
                                : FontStyle.normal,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final log = logs[group.x.toInt()];
                    if (log.isCheatDay) {
                      return BarTooltipItem(
                        l10n.cheatDay,
                        TextStyle(
                          color: cs.onSurface,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    }
                    return BarTooltipItem(
                      '${log.totalCalories.toStringAsFixed(0)} kcal\n',
                      TextStyle(
                        color: cs.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                      children: [
                        TextSpan(
                          text: l10n.tooltipGoal(
                            log.goals.calories.toStringAsFixed(0),
                          ),
                          style: TextStyle(
                            color: cs.onSurfaceVariant,
                            fontWeight: FontWeight.normal,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────
// Macro Bar Chart (7 days)
// ──────────────────────────────────────────────────

class _MacroBarChart extends StatelessWidget {
  const _MacroBarChart({required this.logs});

  final List<DailyLog> logs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final scaler = MediaQuery.textScalerOf(context);

    final groups = logs.asMap().entries.map((e) {
      final l = e.value;
      final isCheat = l.isCheatDay;
      BarChartRodData rod(double val, Color c) => BarChartRodData(
        toY: isCheat ? 0.0 : val,
        width: 8,
        gradient: LinearGradient(
          colors: [c, c.withAlpha(180)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
      );
      return BarChartGroupData(
        x: e.key,
        barsSpace: 2,
        barRods: [
          rod(l.totalProtein, kProteinColor),
          rod(l.totalCarbs, kCarbsColor),
          rod(l.totalFat, kFatColor),
        ],
      );
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          children: [
            _Legend(color: kProteinColor, label: l10n.protein),
            _Legend(color: kCarbsColor, label: l10n.carbs),
            _Legend(color: kFatColor, label: l10n.fat),
          ],
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
            child: SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  barGroups: groups,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (v) =>
                        FlLine(color: cs.outlineVariant, strokeWidth: 0.5),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: scaler.scale(36),
                        getTitlesWidget: (v, meta) => _isBesidesGrid(v, meta)
                            ? const SizedBox()
                            : Text(
                                '${v.toInt()}g',
                                style: TextStyle(
                                  fontSize: 9,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: scaler.scale(28),
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= logs.length) {
                            return const SizedBox();
                          }
                          final step = _dateStep(meta, logs.length, scaler);
                          if (idx % step != 0) return const SizedBox();
                          final isCheat = logs[idx].isCheatDay;
                          return Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              DateFormat('dd/MM').format(logs[idx].date),
                              style: TextStyle(
                                fontSize: 9,
                                color: isCheat
                                    ? kStreakGold.withAlpha(180)
                                    : cs.onSurfaceVariant,
                                fontStyle: isCheat
                                    ? FontStyle.italic
                                    : FontStyle.normal,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final log = logs[group.x.toInt()];
                        if (log.isCheatDay) {
                          return BarTooltipItem(
                            l10n.cheatDay,
                            TextStyle(
                              color: cs.onSurface,
                              fontWeight: FontWeight.bold,
                            ),
                          );
                        }
                        final labels = [l10n.protein, l10n.carbs, l10n.fat];
                        final vals = [
                          log.totalProtein,
                          log.totalCarbs,
                          log.totalFat,
                        ];
                        return BarTooltipItem(
                          '${labels[rodIndex]}: ${vals[rodIndex].toStringAsFixed(1)}g',
                          TextStyle(
                            color: cs.onSurface,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

// ──────────────────────────────────────────────────
// Weight Line Chart
// ──────────────────────────────────────────────────

class _WeightLineChart extends StatelessWidget {
  const _WeightLineChart({required this.logs});

  final List<WeightLog> logs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final scaler = MediaQuery.textScalerOf(context);

    double minY = double.infinity;
    double maxY = double.negativeInfinity;
    // The horizontal axis counts days from the first weight, so gaps between
    // measurements stay visible.
    final first = logs.first.date;
    final spots = logs.map((log) {
      final w = log.weightKg;
      if (w < minY) minY = w;
      if (w > maxY) maxY = w;
      return FlSpot(daysBetween(first, log.date).toDouble(), w);
    }).toList();
    // One average for every measurement, so both lines share their indices.
    final trend = [
      for (final (i, average) in weightTrend(logs).indexed)
        FlSpot(spots[i].x, average),
    ];
    final trendColor = cs.tertiary;
    final span = daysBetween(first, logs.last.date);
    final labelEvery = (span / 4).ceil().clamp(1, span + 1);
    final labelFormat = DateFormat(
      first.year == logs.last.date.year ? 'dd/MM' : 'dd/MM/yy',
    );

    final padding = (maxY - minY) < 1 ? 2.0 : (maxY - minY) * 0.15;
    final chartMinY = (minY - padding).floorToDouble();
    final chartMaxY = (maxY + padding).ceilToDouble();

    final chart = Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
        child: SizedBox(
          height: 220,
          child: LineChart(
            LineChartData(
              minY: chartMinY,
              maxY: chartMaxY,
              lineBarsData: [
                LineChartBarData(
                  // Not curved: with uneven gaps the curve would overshoot.
                  spots: spots,
                  color: cs.primary.withAlpha(90),
                  barWidth: 1.5,
                  dotData: FlDotData(
                    getDotPainter: (spot, p1, p2, p3) => FlDotCirclePainter(
                      radius: 4,
                      color: cs.primary,
                      strokeWidth: 2,
                      strokeColor: cs.surface,
                    ),
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    color: cs.primary.withAlpha(30),
                  ),
                ),
                LineChartBarData(
                  spots: trend,
                  color: trendColor,
                  barWidth: 3,
                  isStrokeCapRound: true,
                  isStrokeJoinRound: true,
                  dotData: const FlDotData(show: false),
                ),
              ],
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (v) =>
                    FlLine(color: cs.outlineVariant, strokeWidth: 0.5),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: scaler.scale(48),
                    getTitlesWidget: (v, _) => Text(
                      '${v.toStringAsFixed(1)} kg',
                      style: TextStyle(fontSize: 9, color: cs.onSurfaceVariant),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: scaler.scale(28),
                    interval: labelEvery.toDouble(),
                    getTitlesWidget: (value, _) {
                      final day = value.round();
                      // The chart also asks for its last day, which could
                      // overlap the label before it.
                      if (day % labelEvery != 0) return const SizedBox();
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          labelFormat.format(
                            DateTime(first.year, first.month, first.day + day),
                          ),
                          style: TextStyle(
                            fontSize: 9,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (touched) => [
                    for (final s in touched)
                      s.barIndex == 0
                          ? LineTooltipItem(
                              '${DateFormat('dd/MM/yy').format(logs[s.spotIndex].date)}\n'
                              '${formatNutrient(s.y)} kg',
                              TextStyle(
                                color: cs.onSurface,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : LineTooltipItem(
                              '${l10n.weightAverage7}\n'
                              '${formatMacro(s.y)} kg',
                              TextStyle(color: trendColor),
                            ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          children: [
            _Legend(color: cs.primary, label: l10n.weightMeasurement),
            _Legend(color: trendColor, label: l10n.weightAverage7),
          ],
        ),
        const SizedBox(height: 8),
        chart,
      ],
    );
  }
}

// ──────────────────────────────────────────────────
// Macro Pie Chart (selected day)
// ──────────────────────────────────────────────────

class _MacroPieChart extends StatelessWidget {
  const _MacroPieChart({required this.log});

  final DailyLog log;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    final proteinKcal = log.totalProtein * 4;
    final carbsKcal = log.totalCarbs * 4;
    final fatKcal = log.totalFat * 9;
    final total = proteinKcal + carbsKcal + fatKcal;

    if (total < 1) {
      return _EmptyChartPlaceholder(message: l10n.noNutritionToday);
    }

    String pctTitle(double kcal) {
      final pct = kcal / total * 100;
      return pct >= 10 ? '${pct.toStringAsFixed(0)}%' : '';
    }

    // D-4: white is intentional on colored pie sections
    final titleStyle = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.bold,
      color: cs.onInverseSurface,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final pie = SizedBox(
              height: 180,
              width: 180,
              child: PieChart(
                PieChartData(
                  sections: [
                    PieChartSectionData(
                      value: proteinKcal,
                      color: kProteinColor,
                      title: pctTitle(proteinKcal),
                      titleStyle: titleStyle,
                      radius: 72,
                    ),
                    PieChartSectionData(
                      value: carbsKcal,
                      color: kCarbsColor,
                      title: pctTitle(carbsKcal),
                      titleStyle: titleStyle,
                      radius: 72,
                    ),
                    PieChartSectionData(
                      value: fatKcal,
                      color: kFatColor,
                      title: pctTitle(fatKcal),
                      titleStyle: titleStyle,
                      radius: 72,
                    ),
                  ],
                  sectionsSpace: 3,
                  centerSpaceRadius: 32,
                ),
              ),
            );
            final legend = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _PieLegendRow(
                  color: kProteinColor,
                  label: l10n.protein,
                  grams: log.totalProtein,
                  kcal: proteinKcal,
                ),
                const SizedBox(height: 10),
                _PieLegendRow(
                  color: kCarbsColor,
                  label: l10n.carbs,
                  grams: log.totalCarbs,
                  kcal: carbsKcal,
                ),
                const SizedBox(height: 10),
                _PieLegendRow(
                  color: kFatColor,
                  label: l10n.fat,
                  grams: log.totalFat,
                  kcal: fatKcal,
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.totalKcal(total.toStringAsFixed(0)),
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            );
            // Below the chart when its words would not fit next to it.
            if (constraints.maxWidth - 196 < widthForFont(context, 96)) {
              return Column(
                children: [pie, const SizedBox(height: 16), legend],
              );
            }
            return Row(
              children: [
                pie,
                const SizedBox(width: 16),
                Expanded(child: legend),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PieLegendRow extends StatelessWidget {
  const _PieLegendRow({
    required this.color,
    required this.label,
    required this.grams,
    required this.kcal,
  });

  final Color color;
  final String label;
  final double grams;
  final double kcal;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              Text(
                '${grams.toStringAsFixed(1)}g · ${kcal.toStringAsFixed(0)} kcal',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ──────────────────────────────────────────────────
// Workout – Macro Correlation Card (30 days)
// ──────────────────────────────────────────────────

class _WorkoutCorrelationCard extends StatelessWidget {
  const _WorkoutCorrelationCard({required this.logsByType});

  final Map<WorkoutType, List<DailyLog>> logsByType;

  static const _icons = {
    WorkoutType.push: Icons.fitness_center,
    WorkoutType.pull: Icons.sports,
    WorkoutType.legs: Icons.directions_run,
    WorkoutType.rest: Icons.bedtime_outlined,
    WorkoutType.light: Icons.directions_walk,
    WorkoutType.upperBody: Icons.accessibility_new_outlined,
    WorkoutType.lowerBody: Icons.airline_seat_legroom_extra_outlined,
    WorkoutType.fullBody: Icons.sports_gymnastics,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    if (logsByType.isEmpty) {
      return _EmptyChartPlaceholder(message: l10n.noWorkoutData);
    }

    final orderedTypes = [
      WorkoutType.push,
      WorkoutType.pull,
      WorkoutType.legs,
      WorkoutType.fullBody,
      WorkoutType.upperBody,
      WorkoutType.lowerBody,
      WorkoutType.rest,
      WorkoutType.light,
    ].where(logsByType.containsKey).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            for (int i = 0; i < orderedTypes.length; i++) ...[
              _WorkoutTypeRow(
                type: orderedTypes[i],
                icon: _icons[orderedTypes[i]]!,
                logs: logsByType[orderedTypes[i]]!,
              ),
              if (i < orderedTypes.length - 1) const SizedBox(height: 20),
            ],
          ],
        ),
      ),
    );
  }
}

class _WorkoutTypeRow extends StatelessWidget {
  const _WorkoutTypeRow({
    required this.type,
    required this.icon,
    required this.logs,
  });

  final WorkoutType type;
  final IconData icon;
  final List<DailyLog> logs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final count = logs.length;
    double ratio(double eaten, double goal) => goal > 0 ? eaten / goal : 0;
    final avgProtein =
        logs.fold(0.0, (s, l) => s + ratio(l.totalProtein, l.goals.protein)) /
        count;
    final avgCarbs =
        logs.fold(0.0, (s, l) => s + ratio(l.totalCarbs, l.goals.carbs)) /
        count;
    final avgFat =
        logs.fold(0.0, (s, l) => s + ratio(l.totalFat, l.goals.fat)) / count;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: cs.primary),
            const SizedBox(width: 6),
            Text(
              '${type.l10nName(l10n)}  ${l10n.workoutDays(count)}',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(color: cs.primary),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _CorrelationRow(label: l10n.protein, rate: avgProtein),
        const SizedBox(height: 5),
        _CorrelationRow(label: l10n.carbs, rate: avgCarbs),
        const SizedBox(height: 5),
        _CorrelationRow(label: l10n.fat, rate: avgFat),
      ],
    );
  }
}

class _CorrelationRow extends StatelessWidget {
  const _CorrelationRow({required this.label, required this.rate});

  final String label;
  final double rate; // actual / goal ratio

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pct = (rate * 100).round().clamp(0, 999);
    final color = rate >= 0.85
        ? kSuccessColor
        : rate >= 0.60
        ? kCarbsColor
        : cs.error;

    return Row(
      children: [
        SizedBox(
          width: 88,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: rate.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: cs.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 40,
          child: Text(
            '%$pct',
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: color),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}

// ──────────────────────────────────────────────────
// Water Stats Card (30 days)
// ──────────────────────────────────────────────────

class _WaterStatsCard extends StatelessWidget {
  const _WaterStatsCard({required this.logs, required this.goalMl});

  final List<DailyLog> logs;
  final int goalMl;

  static const _waterBlue = kWaterColor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final daysWithData = logs.where((l) => l.waterIntake > 0).toList();
    final avgMl = daysWithData.isEmpty
        ? 0.0
        : daysWithData.fold(0.0, (s, l) => s + l.waterIntake) /
              daysWithData.length;
    final daysMetGoal = logs.where((l) => l.waterIntake >= goalMl).length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.water_drop,
                iconColor: _waterBlue,
                label: l10n.dailyAvg,
                value: '${avgMl.toStringAsFixed(0)} ml',
                sub: daysWithData.isEmpty ? l10n.noData : null,
              ),
            ),
            Container(
              width: 1,
              height: 56,
              color: cs.outlineVariant,
              margin: const EdgeInsets.symmetric(horizontal: 16),
            ),
            Expanded(
              child: _StatTile(
                icon: Icons.check_circle_outline,
                iconColor: kSuccessColor,
                label: l10n.daysMetGoal,
                value: l10n.daysCount(daysMetGoal),
                sub: l10n.waterGoalThreshold(goalMl),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────
// General Overview Card (30 days)
// ──────────────────────────────────────────────────

class _GeneralOverviewCard extends StatelessWidget {
  const _GeneralOverviewCard({required this.logs});

  final List<DailyLog> logs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final cheatDays = logs.where((l) => l.isCheatDay).length;
    final nonCheat = logs
        .where((l) => !l.isCheatDay && l.meals.isNotEmpty)
        .toList();
    final n = nonCheat.length;
    final avgCal = n == 0
        ? 0.0
        : nonCheat.fold(0.0, (s, l) => s + l.totalCalories) / n;
    final avgProtein = n == 0
        ? 0.0
        : nonCheat.fold(0.0, (s, l) => s + l.totalProtein) / n;
    final avgCarbs = n == 0
        ? 0.0
        : nonCheat.fold(0.0, (s, l) => s + l.totalCarbs) / n;
    final avgFat = n == 0
        ? 0.0
        : nonCheat.fold(0.0, (s, l) => s + l.totalFat) / n;

    final extraKeys = <String>{};
    for (final l in nonCheat) {
      extraKeys.addAll(l.totalExtraNutrients.keys);
    }
    final avgExtra = <String, double>{
      for (final key in extraKeys)
        key: n == 0
            ? 0.0
            : nonCheat.fold(
                    0.0,
                    (s, l) => s + (l.totalExtraNutrients[key] ?? 0.0),
                  ) /
                  n,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    icon: Icons.cake_outlined,
                    iconColor: kStreakGold,
                    label: l10n.cheatDay,
                    value: l10n.daysCount(cheatDays),
                    sub: l10n.last30Days,
                  ),
                ),
                Container(
                  width: 1,
                  height: 56,
                  color: cs.outlineVariant,
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                ),
                Expanded(
                  child: _StatTile(
                    icon: Icons.local_fire_department_outlined,
                    iconColor: cs.primary,
                    label: l10n.avgDailyCalories,
                    value: '${avgCal.toStringAsFixed(0)} kcal',
                    sub: l10n.excludingCheatDays,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _StatTile(
              icon: Icons.egg_outlined,
              iconColor: kProteinColor,
              label: l10n.avgDailyProtein,
              value: '${avgProtein.toStringAsFixed(1)} g',
              sub: l10n.excludingCheatDays,
              horizontal: true,
            ),
            const SizedBox(height: 16),
            _StatTile(
              icon: Icons.grain_outlined,
              iconColor: kCarbsColor,
              label: l10n.avgDailyCarbs,
              value: '${avgCarbs.toStringAsFixed(1)} g',
              sub: l10n.excludingCheatDays,
              horizontal: true,
            ),
            const SizedBox(height: 16),
            _StatTile(
              icon: Icons.water_drop_outlined,
              iconColor: kFatColor,
              label: l10n.avgDailyFat,
              value: '${avgFat.toStringAsFixed(1)} g',
              sub: l10n.excludingCheatDays,
              horizontal: true,
            ),
            if (avgExtra.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Divider(),
              for (final entry in avgExtra.entries) ...[
                const SizedBox(height: 12),
                _StatTile(
                  icon: Icons.science_outlined,
                  iconColor: const Color(0xFF80CBC4),
                  label: l10n.avgDailyCustom(entry.key),
                  value: '${entry.value.toStringAsFixed(1)} g',
                  sub: l10n.excludingCheatDays,
                  horizontal: true,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────
// Stat Tile — O-9: dead code removed, clean if/else
// ──────────────────────────────────────────────────

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.sub,
    this.horizontal = false,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String? sub;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    if (horizontal) {
      return Row(
        children: [
          Icon(icon, size: 22, color: iconColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  label,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                ),
                if (sub != null)
                  Text(
                    sub!,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant.withAlpha(160),
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 22, color: iconColor),
        const SizedBox(height: 6),
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        if (sub != null) ...[
          const SizedBox(height: 2),
          Text(
            sub!,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: cs.onSurfaceVariant.withAlpha(160),
              fontSize: 10,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}
