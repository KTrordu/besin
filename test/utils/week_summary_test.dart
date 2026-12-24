import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/daily_log.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/weight_log.dart';
import 'package:kalori_takip/utils/days.dart';
import 'package:kalori_takip/utils/week_summary.dart';

final _monday = DateTime(2026, 12, 21);

DailyLog _day(
  int offset, {
  double? calories,
  int water = 0,
  bool cheat = false,
  WorkoutType workout = WorkoutType.none,
}) => DailyLog(
  date: addDays(_monday, offset),
  meals: [
    if (calories != null)
      Meal(
        id: '$offset',
        name: 'Food',
        calories: calories,
        protein: calories / 10,
        carbs: calories / 20,
        fat: calories / 40,
        timestamp: _monday,
        mealTime: const TimeOfDay(hour: 8, minute: 0),
        mealType: MealType.lunch,
      ),
  ],
  goals: DailyGoals.defaultGoals,
  waterIntake: water,
  isCheatDay: cheat,
  workoutType: workout,
);

void main() {
  WeekSummary summary(
    List<DailyLog> logs, {
    int today = 7,
    List<WeightLog> weights = const [],
    Set<int> exercises = const {},
  }) => WeekSummary.of(
    _monday,
    today: addDays(_monday, today),
    logOf: (day) => logs.firstWhere(
      (log) => log.date == day,
      orElse: () => _day(daysBetween(_monday, day)),
    ),
    isSuccessful: (log) => log.isCheatDay || log.totalCalories >= 1800,
    hasExercises: (day) => exercises.contains(daysBetween(_monday, day)),
    weightLogs: weights,
  );

  test('the week starts on Monday', () {
    for (var i = 0; i < 7; i++) {
      expect(mondayOf(addDays(_monday, i)), _monday);
    }
    expect(mondayOf(DateTime(2027, 1, 3)), DateTime(2026, 12, 28));
  });

  test('days without a record do not pull the average down', () {
    final week = summary([
      _day(0, calories: 2000, water: 1000),
      _day(3, calories: 1000),
      _day(6, water: 3000),
    ]);
    expect(week.averagedDays, 2);
    expect(week.calories, 1500);
    expect(week.protein, 150);
    expect(week.carbs, 75);
    expect(week.fat, 37.5);
    expect(week.waterMl, 2000);
  });

  test('today, cheat days and later days are not averaged', () {
    final week = summary([
      _day(0, calories: 2000, water: 2000),
      _day(1, calories: 5000, water: 100, cheat: true),
      _day(3, calories: 1900, water: 500), // today
      _day(5, calories: 9000, water: 9000), // planned
    ], today: 3);
    expect(week.averagedDays, 1);
    expect(week.calories, 2000);
    expect(week.waterMl, 2000);
    // By the streak rule: Monday, the cheat day and today, not the plan.
    expect(week.goalDays, 3);
  });

  test('an empty week has no averages', () {
    final week = summary([]);
    expect(
      [week.calories, week.waterMl, week.weightChangeKg],
      [null, null, null],
    );
    expect([week.averagedDays, week.goalDays, week.workoutDays], [0, 0, 0]);
  });

  test('a workout is a label other than rest, or logged sets', () {
    final week = summary(
      [
        _day(0, workout: WorkoutType.push),
        _day(1, workout: WorkoutType.rest),
        _day(2, workout: WorkoutType.light),
        _day(6, workout: WorkoutType.legs), // later than today
      ],
      today: 4,
      exercises: {0, 3, 5},
    );
    expect(week.workoutDays, 3); // Monday, Wednesday, Thursday
  });

  group('weight change', () {
    double? change(Map<int, double> weights) => summary(
      [],
      weights: [
        for (final MapEntry(key: day, value: kg) in weights.entries)
          WeightLog(date: addDays(_monday, day), weightKg: kg),
      ],
    ).weightChangeKg;

    test('is measured from the end of the week before', () {
      expect(change({-6: 82, -1: 81, 0: 80.5, 6: 80, 7: 70}), -1);
    });
    test('falls back to the first weight of the week', () {
      expect(change({-8: 90, 1: 80, 5: 81}), 1);
    });
    test('needs two weights', () {
      expect(change({-8: 90, 3: 80}), isNull);
      expect(change({-3: 90}), isNull);
    });
  });
}
