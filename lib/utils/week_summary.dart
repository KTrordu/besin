import '../models/daily_log.dart';
import '../models/weight_log.dart';
import 'days.dart';

/// The Monday of the week [day] is in.
DateTime mondayOf(DateTime day) => addDays(day, 1 - day.weekday);

/// What one week, Monday to Sunday, looked like. An average is null when no
/// day counts towards it.
class WeekSummary {
  const WeekSummary({
    required this.start,
    required this.averagedDays,
    this.calories,
    this.protein,
    this.carbs,
    this.fat,
    this.waterMl,
    required this.goalDays,
    this.weightChangeKg,
    required this.workoutDays,
  });

  final DateTime start;

  /// How many days are in the averages of food.
  final int averagedDays;
  final double? calories;
  final double? protein;
  final double? carbs;
  final double? fat;
  final double? waterMl;

  /// Days that count for the streak, so cheat days too.
  final int goalDays;
  final double? weightChangeKg;
  final int workoutDays;

  /// Averages leave out days without a record, cheat days and [today], which
  /// is not over yet. The numbers of days do count today, but nothing planned
  /// for later. [hasExercises] tells whether sets were logged on a day.
  factory WeekSummary.of(
    DateTime start, {
    required DateTime today,
    required DailyLog Function(DateTime day) logOf,
    required bool Function(DailyLog log) isSuccessful,
    required bool Function(DateTime day) hasExercises,
    required List<WeightLog> weightLogs,
  }) {
    final days = [
      for (var i = 0; i < 7; i++)
        if (!addDays(start, i).isAfter(today)) logOf(addDays(start, i)),
    ];
    final finished = days.where(
      (log) => !log.isCheatDay && daysBetween(log.date, today) > 0,
    );
    final eaten = finished.where((log) => log.meals.isNotEmpty).toList();
    final drunk = finished.where((log) => log.waterIntake > 0).toList();

    return WeekSummary(
      start: start,
      averagedDays: eaten.length,
      calories: _average(eaten, (log) => log.totalCalories),
      protein: _average(eaten, (log) => log.totalProtein),
      carbs: _average(eaten, (log) => log.totalCarbs),
      fat: _average(eaten, (log) => log.totalFat),
      waterMl: _average(drunk, (log) => log.waterIntake.toDouble()),
      goalDays: days.where(isSuccessful).length,
      weightChangeKg: _weightChange(weightLogs, start),
      workoutDays: days
          .where(
            (log) => _isTraining(log.workoutType) || hasExercises(log.date),
          )
          .length,
    );
  }

  static double? _average(List<DailyLog> logs, double Function(DailyLog) of) =>
      logs.isEmpty
      ? null
      : logs.fold(0.0, (sum, log) => sum + of(log)) / logs.length;

  static bool _isTraining(WorkoutType type) =>
      type != WorkoutType.none && type != WorkoutType.rest;

  /// From the last weight of the week before, or else the first one of this
  /// week, to the last one of this week. [logs] are sorted by date.
  static double? _weightChange(List<WeightLog> logs, DateTime start) {
    List<WeightLog> within(int from, int to) => [
      for (final log in logs)
        if (daysBetween(start, log.date) case final day
            when day >= from && day < to)
          log,
    ];
    final week = within(0, 7);
    if (week.isEmpty) return null;
    final before = within(-7, 0);
    if (before.isEmpty && week.length == 1) return null;
    final from = before.isEmpty ? week.first : before.last;
    return week.last.weightKg - from.weightKg;
  }
}
