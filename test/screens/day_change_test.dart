import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/daily_log.dart';
import 'package:kalori_takip/models/exercise_log.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/recipe.dart';
import 'package:kalori_takip/screens/add_edit_meal_screen.dart';
import 'package:kalori_takip/screens/add_meal_group_screen.dart';
import 'package:kalori_takip/screens/dashboard_screen.dart';
import 'package:kalori_takip/screens/use_recipe_sheet.dart';
import 'package:kalori_takip/screens/workout_screen.dart';
import 'package:kalori_takip/widgets/day_change_watcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

final _monday = DateTime(2026, 6, 1);
final _tuesday = DateTime(2026, 6, 2);

Meal _meal(String id, {double calories = 100, double protein = 0}) => Meal(
  id: id,
  name: 'Soup $id',
  calories: calories,
  protein: protein,
  carbs: 0,
  fat: 0,
  timestamp: _monday,
  mealType: MealType.dinner,
);

void main() {
  late DateTime now;
  late TestApp app;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    now = DateTime(2026, 6, 1, 23, 50);
    app = await TestApp.create(clock: () => now);
  });

  DailyLog? logOf(DateTime day) {
    for (final log in app.nutrition.allDailyLogs) {
      if (log.date == day) return log;
    }
    return null;
  }

  Future<void> passMidnight() async {
    now = DateTime(2026, 6, 2, 0, 2);
    await app.nutrition.refreshToday();
    app.workout.refreshToday();
  }

  // ── B-05: moving to the new day ───────────────

  testWidgets('an open app moves to the new day at midnight', (t) async {
    await app.pump(
      t,
      DayChangeWatcher(clock: () => now, child: const SizedBox()),
    );
    expect(app.nutrition.selectedDate, _monday);
    now = DateTime(2026, 6, 2, 0, 0, 1);
    await t.pump(const Duration(minutes: 10, seconds: 1));
    expect(app.nutrition.selectedDate, _tuesday);
    expect(app.workout.selectedDate, _tuesday);

    // The timer re-arms for the following night.
    now = DateTime(2026, 6, 3, 0, 0, 1);
    await t.pump(const Duration(days: 1));
    expect(app.nutrition.selectedDate, DateTime(2026, 6, 3));
  });

  testWidgets('returning to the app the next day moves to the new day', (
    t,
  ) async {
    await app.pump(
      t,
      DayChangeWatcher(clock: () => now, child: const SizedBox()),
    );
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now = DateTime(2026, 6, 2, 0, 10);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(app.nutrition.selectedDate, _tuesday);
    expect(app.workout.selectedDate, _tuesday);
  });

  test('a day the user picked stays selected', () async {
    final earlier = DateTime(2026, 5, 20);
    app.nutrition.selectDate(earlier);
    app.workout.selectDate(earlier);
    await passMidnight();
    expect(app.nutrition.selectedDate, earlier);
    expect(app.workout.selectedDate, earlier);
  });

  test('the streak is recalculated for the new day', () async {
    await app.nutrition.addMeal(
      _meal('a', calories: 2500, protein: 200),
      day: DateTime(2026, 5, 31),
    );
    expect(app.nutrition.streakData.currentStreak, 1);
    await passMidnight(); // Monday ended without meeting its goals
    expect(app.nutrition.streakData.currentStreak, 0);
    expect((await app.storage.loadStreakData()).currentStreak, 0);
  });

  // ── Forms left open over midnight ─────────────

  testWidgets('an edit form saves to the day it was opened on', (t) async {
    final meal = _meal('a');
    await app.nutrition.addMeal(meal);
    await app.open(t, AddEditMealScreen(meal: meal));
    await t.enterText(field(en.caloriesKcal), '250');
    await passMidnight();
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, en.save));
    await t.pumpAndSettle();
    expect(logOf(_monday)!.meals.single.calories, 250);
    expect(logOf(_tuesday), isNull);
  });

  testWidgets('deleting from an open edit form uses its own day', (t) async {
    final meal = _meal('a');
    await app.nutrition.addMeal(meal);
    await app.open(t, AddEditMealScreen(meal: meal));
    await passMidnight();
    await t.tap(find.byIcon(Icons.delete_outline));
    await t.pumpAndSettle();
    await t.tap(find.text(en.delete));
    await t.pumpAndSettle();
    expect(logOf(_monday)!.meals, isEmpty);
  });

  testWidgets('a new meal is added to the day the form was opened on', (
    t,
  ) async {
    await app.open(t, const AddEditMealScreen());
    await t.enterText(field(en.mealName), 'Late snack');
    for (final label in [en.caloriesKcal, en.proteinG, en.carbsG, en.fatG]) {
      await t.enterText(field(label), '10');
    }
    await passMidnight();
    await t.tap(find.widgetWithText(FilledButton, en.add));
    await t.pumpAndSettle();
    expect(logOf(_monday)!.meals.single.name, 'Late snack');
    expect(logOf(_tuesday), isNull);
  });

  testWidgets('a group edit saves to the day it was opened on', (t) async {
    final meal = Meal.fromItems(
      id: 'g',
      name: 'Dinner',
      items: const [
        MealItem(
          id: 'i',
          name: 'Rice',
          calories: 200,
          protein: 4,
          carbs: 45,
          fat: 0,
        ),
      ],
      timestamp: _monday,
      mealType: MealType.dinner,
    );
    await app.nutrition.addMeal(meal);
    await app.open(t, AddMealGroupScreen(meal: meal));
    await t.enterText(find.byType(TextField).first, 'Late dinner');
    await passMidnight();
    await t.tap(find.widgetWithText(FilledButton, en.save));
    await t.pumpAndSettle();
    expect(logOf(_monday)!.meals.single.name, 'Late dinner');
  });

  testWidgets('a recipe is logged to the day its sheet was opened on', (
    t,
  ) async {
    final recipe = Recipe(
      id: 'r',
      name: 'Oats',
      ingredients: const [
        RecipeIngredient(
          id: 'i',
          name: 'Oats',
          calories: 400,
          protein: 12,
          carbs: 60,
          fat: 8,
        ),
      ],
      createdAt: _monday,
    );
    await app.open(t, Scaffold(body: UseRecipeSheet(recipe: recipe)));
    await passMidnight();
    await t.tap(find.text(en.logRecipe));
    await t.pumpAndSettle();
    expect(logOf(_monday)!.meals, hasLength(1));
    expect(logOf(_tuesday), isNull);
  });

  testWidgets('confirming a dashboard delete after midnight still works', (
    t,
  ) async {
    await app.nutrition.addMeal(_meal('a'));
    // The streak banner animates forever; mute it so pumpAndSettle can settle.
    await app.pump(
      t,
      const TickerMode(enabled: false, child: DashboardScreen()),
    );
    await t.tap(find.byType(PopupMenuButton<String>));
    await t.pumpAndSettle();
    await t.tap(find.text(en.delete));
    await t.pumpAndSettle();
    await passMidnight();
    await t.tap(find.text(en.delete));
    await t.pumpAndSettle();
    expect(logOf(_monday)!.meals, isEmpty);
  });

  // ── Workout tab ───────────────────────────────

  group('workout sheets open over midnight', () {
    Future<void> openWithSquat(WidgetTester t) async {
      await app.workout.addEntry(
        ExerciseEntry(
          id: 'e',
          name: 'Squat',
          sets: const [ExerciseSet(reps: 8, weightKg: 60)],
          timestamp: _monday,
        ),
      );
      await app.pump(t, const WorkoutScreen());
    }

    testWidgets('a set is added to the original day', (t) async {
      await openWithSquat(t);
      await t.tap(find.text(en.addSet));
      await t.pumpAndSettle();
      await t.enterText(field(en.reps), '5');
      await t.enterText(field(en.weightKg), '62,5');
      await passMidnight();
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, en.add));
      await t.pumpAndSettle();
      final sets = app.workout.entriesFor(_monday).single.sets;
      expect(sets, hasLength(2));
      expect(sets.last.weightKg, 62.5);
    });

    testWidgets('an exercise is deleted from the original day', (t) async {
      await openWithSquat(t);
      await t.tap(find.byIcon(Icons.delete_outline));
      await t.pumpAndSettle();
      await passMidnight();
      await t.pumpAndSettle();
      await t.tap(find.text(en.delete));
      await t.pumpAndSettle();
      expect(app.workout.entriesFor(_monday), isEmpty);
    });

    testWidgets('a new exercise goes to the original day', (t) async {
      await app.pump(t, const WorkoutScreen());
      await t.tap(find.text(en.addExercise));
      await t.pumpAndSettle();
      await t.enterText(field(en.exerciseName), 'Row');
      await t.enterText(field(en.reps), '10');
      await passMidnight();
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, en.add));
      await t.pumpAndSettle();
      expect(app.workout.entriesFor(_monday).single.name, 'Row');
      expect(app.workout.entriesFor(_tuesday), isEmpty);
    });
  });

  // ── B-10 ──────────────────────────────────────

  test('new goals apply from today on and leave past days alone', () async {
    final sunday = DateTime(2026, 5, 31);
    await app.nutrition.addMeal(_meal('a'), day: sunday);
    await app.nutrition.addMeal(_meal('b'));
    await app.nutrition.addMeal(_meal('c'), day: _tuesday);
    const goals = DailyGoals(calories: 1800, protein: 90, carbs: 200, fat: 60);
    await app.nutrition.updateDefaultGoals(goals);

    expect(logOf(sunday)!.goals.calories, DailyGoals.defaultGoals.calories);
    expect(logOf(_monday)!.goals.calories, 1800);
    expect(logOf(_tuesday)!.goals.calories, 1800);
    final stored = await app.storage.loadDailyLogs();
    expect(stored['2026-06-01']!.goals.calories, 1800);
    expect(stored['2026-05-31']!.goals.calories, 2000);
  });

  test('new goals change whether today counts for the streak', () async {
    await app.nutrition.addMeal(_meal('a', calories: 1800, protein: 100));
    expect(app.nutrition.todayGoalsMet, false);
    await app.nutrition.updateDefaultGoals(
      const DailyGoals(calories: 1800, protein: 100, carbs: 200, fat: 60),
    );
    expect(app.nutrition.todayGoalsMet, true);
    expect(app.nutrition.streakData.currentStreak, 1);
  });
}
