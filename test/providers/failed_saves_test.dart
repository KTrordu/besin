import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/daily_log.dart';
import 'package:kalori_takip/models/exercise_log.dart';
import 'package:kalori_takip/models/food_category_sort_preset.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/recipe.dart';
import 'package:kalori_takip/models/saved_food.dart';

import '../helpers/phone_prefs.dart';
import '../helpers/test_app.dart';

// B-32: a change that cannot be written must leave everything as it was.

final _today = DateTime(2026, 12, 24);
final _yesterday = DateTime(2026, 12, 23);

const _goals = DailyGoals(calories: 1800, protein: 120, carbs: 200, fat: 60);

Meal _meal(String id) => Meal(
  id: id,
  name: 'Meal $id',
  calories: 2500,
  protein: 200,
  carbs: 300,
  fat: 80,
  timestamp: _today,
  mealType: MealType.lunch,
);

SavedFood _food(String id, {String? categoryId}) => SavedFood(
  id: id,
  name: 'Food $id',
  calories: 100,
  protein: 1,
  carbs: 2,
  fat: 3,
  categoryId: categoryId,
  createdAt: _today,
);

ExerciseEntry _exercise(String id) => ExerciseEntry(
  id: id,
  name: 'Squat $id',
  sets: const [ExerciseSet(reps: 5, weightKg: 100)],
  timestamp: _today,
);

SavedExercise _template(String id) =>
    SavedExercise(id: id, name: 'Bench $id', sets: const [], createdAt: _today);

/// An app with a record of every kind.
Future<TestApp> _open() async {
  final app = await TestApp.create(clock: () => DateTime(2026, 12, 24, 10));
  if (app.library.savedFoods.isNotEmpty) return app;
  await app.nutrition.addMeal(_meal('a'), day: _yesterday);
  await app.nutrition.addMeal(_meal('b'), day: _today);
  await app.nutrition.saveWeight(80, day: _yesterday);
  await app.nutrition.addCustomNutrient('Fiber');
  await app.library.addSavedFood(_food('1', categoryId: 'cat_protein'));
  await app.library.addRecipe(
    Recipe(id: 'r', name: 'Soup', ingredients: const [], createdAt: _today),
  );
  await app.library.addCategorySortPreset('Mine', [
    'cat_snacks',
    'cat_protein',
    'cat_breakfast',
  ]);
  await app.workout.addEntry(_exercise('e'));
  await app.workout.addSavedExercise(_template('t'));
  return app;
}

/// Everything the user can see, for comparing.
String _stateOf(TestApp app) {
  final n = app.nutrition;
  final l = app.library;
  final w = app.workout;
  return const JsonEncoder.withIndent(' ').convert({
    'days': [for (final d in n.allDailyLogs) d.toJson()],
    'weights': [for (final x in n.weightLogs) x.toJson()],
    'goals': n.defaultGoals.toJson(),
    'streak': n.streakData.toJson(),
    'water': [n.waterGoalMl, n.waterGlassMl],
    'settings': [
      n.enableWorkoutTracking,
      n.trackProtein,
      n.trackCarbs,
      n.trackFat,
      n.streakRequireCalories,
      n.streakRequireProtein,
      n.streakRequireCarbs,
      n.streakRequireFat,
      n.streakThreshold,
    ],
    'nutrients': n.customNutrients,
    'foods': [for (final f in l.savedFoods) f.toJson()],
    'recipes': [for (final r in l.recipes) r.toJson()],
    'categories': [for (final c in l.categories) c.toJson()],
    'presets': [for (final p in l.categorySortPresets) p.toJson()],
    'sort': l.categorySortSelection.toJson(),
    'exercises': [for (final e in w.entriesFor(_today)) e.toJson()],
    'templates': [for (final e in w.savedExercises) e.toJson()],
  });
}

final _changes = <String, Future<void> Function(TestApp app)>{
  'water': (a) => a.nutrition.addWater(250),
  'workout type': (a) => a.nutrition.updateWorkoutType(WorkoutType.push),
  'cheat day': (a) => a.nutrition.updateCheatDay(true),
  'goals': (a) => a.nutrition.updateDefaultGoals(_goals),
  'goals and water settings': (a) => a.nutrition.updateDefaultGoals(
    _goals,
    waterGoalMl: 1500,
    waterGlassMl: 300,
  ),
  'weight': (a) => a.nutrition.saveWeight(81, day: _today),
  'moved weight': (a) =>
      a.nutrition.saveWeight(81, day: _today, replacing: _yesterday),
  'deleted weight': (a) => a.nutrition.deleteWeight(_yesterday),
  'workout tracking': (a) => a.nutrition.setEnableWorkoutTracking(false),
  'protein tracking': (a) => a.nutrition.setTrackProtein(false),
  'carbs tracking': (a) => a.nutrition.setTrackCarbs(false),
  'fat tracking': (a) => a.nutrition.setTrackFat(false),
  'new nutrient': (a) => a.nutrition.addCustomNutrient('Salt'),
  'removed nutrient': (a) => a.nutrition.removeCustomNutrient('Fiber'),
  'streak calories': (a) => a.nutrition.setStreakRequireCalories(false),
  'streak protein': (a) => a.nutrition.setStreakRequireProtein(false),
  'streak carbs': (a) => a.nutrition.setStreakRequireCarbs(true),
  'streak fat': (a) => a.nutrition.setStreakRequireFat(true),
  'streak threshold': (a) => a.nutrition.updateStreakThreshold(0.5),
  'meal': (a) => a.nutrition.addMeal(_meal('c')),
  'deleted meal': (a) => a.nutrition.deleteMeal('b'),
  'food': (a) => a.library.addSavedFood(_food('2')),
  'deleted food': (a) => a.library.deleteSavedFood('1'),
  'deleted recipe': (a) => a.library.deleteRecipe('r'),
  'category': (a) => a.library.addCategory('Drinks'),
  'renamed category': (a) => a.library.renameCategory('cat_protein', 'Meat'),
  'deleted category': (a) => a.library.deleteCategory('cat_protein'),
  'category sort': (a) => a.library.selectCategorySort(
    const FoodCategorySortSelection(mode: FoodCategorySortMode.alphabetical),
  ),
  'reordered preset': (a) => a.library.reorderCategories([
    'cat_protein',
    'cat_snacks',
    'cat_breakfast',
  ]),
  'preset': (a) =>
      a.library.addCategorySortPreset('Other', ['cat_snacks', 'cat_protein']),
  'deleted preset': (a) => a.library.deleteCategorySortPreset(
    a.library.categorySortPresets.single.id,
  ),
  'exercise': (a) => a.workout.addEntry(_exercise('f')),
  'edited exercise': (a) =>
      a.workout.updateEntry(_exercise('e').copyWith(sets: const [])),
  'deleted exercise': (a) => a.workout.deleteEntry('e'),
  'set': (a) =>
      a.workout.addSet('e', const ExerciseSet(reps: 3, weightKg: 110)),
  'removed set': (a) => a.workout.removeSet('e', 0),
  'saved exercise': (a) => a.workout.addSavedExercise(_template('u')),
  'deleted saved exercise': (a) => a.workout.deleteSavedExercise('t'),
  'unsaved exercise': (a) => a.workout.deleteSavedExerciseByName('Bench t'),
};

void main() {
  _changes.forEach((name, change) {
    test('$name: a failed write changes nothing, now or later', () async {
      // Changes of several keys fail once at every one of them.
      for (var failing = 1; ; failing++) {
        final prefs = PhonePrefs.install();
        final app = await _open();
        final before = _stateOf(app);

        var writes = 0;
        String? failed;
        prefs.fails = (key) {
          if (++writes != failing) return false;
          failed = key;
          return true;
        };
        Object? error;
        try {
          await change(app);
        } catch (e) {
          error = e;
        }
        prefs.fails = (_) => false;
        // The streak is worked out again from the days, so it may fail.
        if (failed == null || failed == 'streak_data') {
          expect(failing, greaterThan(1), reason: 'nothing was written');
          expect(error, isNull);
          expect(_stateOf(app), isNot(before));
          break;
        }

        expect(error, isNotNull, reason: '$failed failed silently');
        expect(_stateOf(app), before, reason: failed);

        // Another record that is written afterwards must not bring it along.
        await app.storage.saveFormDrafts(const []);
        PhonePrefs.install(prefs.disk);
        expect(_stateOf(await _open()), before, reason: '$failed, reopened');
      }
    });
  });

  group('quick taps', () {
    late PhonePrefs prefs;
    late TestApp app;

    setUp(() async {
      prefs = PhonePrefs.install();
      app = await _open();
    });

    /// Makes the given writes of the days fail, counted from 1. Putting the old
    /// value back afterwards fails too, as it would on a full phone.
    void failDays(Set<int> failing) {
      var writes = 0;
      var puttingBack = false;
      prefs.fails = (key) {
        if (key != 'daily_logs') return false;
        if (puttingBack) {
          puttingBack = false;
          return true;
        }
        return puttingBack = failing.contains(++writes);
      };
    }

    Future<int> waterAfterReopening() async {
      PhonePrefs.install(prefs.disk);
      return (await _open()).nutrition.currentDailyLog.waterIntake;
    }

    /// Adds [amounts] at once; returns which of them were saved.
    Future<List<bool>> tap(List<int> amounts) => Future.wait([
      for (final ml in amounts)
        app.nutrition.addWater(ml).then((_) => true, onError: (_) => false),
    ]);

    for (final (failing, saved) in [
      (<int>{}, [true, true, true]),
      ({1}, [false, true, true]),
      ({2}, [true, false, true]),
      ({3}, [true, true, false]),
      ({1, 2}, [false, false, true]),
      ({2, 3}, [true, false, false]),
      ({1, 2, 3}, [false, false, false]),
    ]) {
      test('water, failing: $failing', () async {
        failDays(failing);
        expect(await tap([250, 300, 400]), saved);
        final expected =
            (saved[0] ? 250 : 0) + (saved[1] ? 300 : 0) + (saved[2] ? 400 : 0);
        expect(app.nutrition.currentDailyLog.waterIntake, expected);
        expect(await waterAfterReopening(), expected);
      });
    }

    test('a failed glass does not take a meal back', () async {
      failDays({1});
      final water = tap([250]);
      await app.nutrition.addMeal(_meal('c'));
      expect(await water, [false]);
      final log = app.nutrition.currentDailyLog;
      expect([for (final m in log.meals) m.id], ['b', 'c']);
      expect(log.waterIntake, 0);
    });

    test('a tap counts for the day it was made on', () async {
      final taps = tap([250, 250]);
      app.nutrition.selectDate(_yesterday);
      await taps;
      expect(app.nutrition.dailyLogOf(_today).waterIntake, 500);
      expect(app.nutrition.dailyLogOf(_yesterday).waterIntake, 0);
    });

    test('goals of the days and the default stay together', () async {
      failDays({1});
      final failed = expectLater(
        app.nutrition.updateDefaultGoals(_goals),
        throwsA(anything),
      );
      const other = DailyGoals(calories: 1, protein: 2, carbs: 3, fat: 4);
      await app.nutrition.updateDefaultGoals(other);
      await failed;
      expect(app.nutrition.defaultGoals.toJson(), other.toJson());
      expect(app.nutrition.currentDailyLog.goals.toJson(), other.toJson());
    });
  });

  test('a first start that cannot write still opens', () async {
    PhonePrefs.install().fails = (_) => true;
    final app = await TestApp.create();
    expect(app.library.categories, hasLength(3));
  });
}
