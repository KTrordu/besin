import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/daily_log.dart';
import 'package:kalori_takip/models/exercise_log.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/recipe.dart';
import 'package:kalori_takip/screens/add_edit_meal_screen.dart';
import 'package:kalori_takip/screens/add_meal_group_screen.dart';
import 'package:kalori_takip/screens/exercise_stats_screen.dart';
import 'package:kalori_takip/screens/recipe_edit_screen.dart';
import 'package:kalori_takip/screens/stats_screen.dart';
import 'package:kalori_takip/screens/use_recipe_sheet.dart';
import 'package:kalori_takip/screens/workout_screen.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

/// Takes a moment to write, like a real phone.
class _SlowStorage extends StorageService {
  static const _delay = Duration(milliseconds: 200);

  @override
  Future<void> saveDailyLogs(Map<String, DailyLog> logs) async {
    await Future<void>.delayed(_delay);
    await super.saveDailyLogs(logs);
  }

  @override
  Future<void> saveRecipes(List<Recipe> recipes) async {
    await Future<void>.delayed(_delay);
    await super.saveRecipes(recipes);
  }
}

// B-19
void main() {
  late TestApp app;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    app = await TestApp.create();
  });

  group('two quick taps', () {
    setUp(() async => app = await TestApp.create(storage: _SlowStorage()));

    /// Taps [label] twice before the first tap has closed the screen.
    Future<void> doubleTap(WidgetTester t, String label) async {
      final button = find.text(label).last;
      await t.ensureVisible(button);
      await t.pumpAndSettle();
      await t.tap(button);
      await t.pump(const Duration(milliseconds: 80));
      await t.tap(button, warnIfMissed: false);
      await t.pumpAndSettle();
    }

    /// The host page must still be there: a second pop would close it too.
    void expectOneMeal() {
      expect(app.nutrition.currentDailyLog.meals, hasLength(1));
      expect(find.text('open'), findsOneWidget);
    }

    testWidgets('add one meal', (t) async {
      await app.open(t, const AddEditMealScreen());
      await t.enterText(field(en.mealName), 'Egg');
      await t.enterText(field(en.caloriesKcal), '78');
      await t.enterText(field(en.proteinG), '6');
      await t.enterText(field(en.carbsG), '1');
      await t.enterText(field(en.fatG), '5');
      await doubleTap(t, en.add);
      expectOneMeal();
    });

    testWidgets('add one meal group', (t) async {
      await app.open(
        t,
        const AddMealGroupScreen(
          initialName: 'Lunch',
          initialItems: [
            MealItem(
              id: 'i',
              name: 'Rice',
              calories: 100,
              protein: 1,
              carbs: 1,
              fat: 1,
            ),
          ],
        ),
      );
      await doubleTap(t, en.add);
      expectOneMeal();
    });

    final recipe = Recipe(
      id: 'r',
      name: 'Soup',
      ingredients: const [
        RecipeIngredient(
          id: 'i',
          name: 'Lentil',
          calories: 100,
          protein: 1,
          carbs: 1,
          fat: 1,
        ),
      ],
      createdAt: DateTime(2026),
    );

    testWidgets('log a recipe once', (t) async {
      await app.open(t, Scaffold(body: UseRecipeSheet(recipe: recipe)));
      await doubleTap(t, en.logRecipe);
      expectOneMeal();
    });

    testWidgets('close only the recipe editor', (t) async {
      app.library.addRecipe(recipe);
      await t.pump(const Duration(seconds: 1));
      await app.open(t, RecipeEditScreen(recipe: recipe));
      await doubleTap(t, en.save);
      expect(find.text('open'), findsOneWidget);
    });
  });

  testWidgets('the calorie chart has room for days far over the goal', (
    t,
  ) async {
    await app.nutrition.addMeal(
      Meal(
        id: 'm',
        name: 'Feast',
        calories: 5200,
        protein: 1,
        carbs: 1,
        fat: 1,
        timestamp: DateTime.now(),
        mealType: MealType.dinner,
      ),
    );
    await app.pump(t, const StatsScreen());
    final chart = t.widget<BarChart>(find.byType(BarChart).first);
    expect(chart.data.maxY, greaterThan(5200));
  });

  group('workouts', () {
    const sets = [ExerciseSet(reps: 8, weightKg: 61.25)];

    testWidgets('show the exact weight', (t) async {
      await app.workout.addEntry(
        ExerciseEntry(
          id: 'e',
          name: 'Bench',
          sets: sets,
          timestamp: DateTime.now(),
        ),
      );
      await app.pump(t, const WorkoutScreen());
      expect(find.text(en.setSummary(8, '61.25')), findsOneWidget);
      await app.pump(t, const ExerciseStatsScreen(exerciseName: 'Bench'));
      expect(find.text(en.setSummary(8, '61.25')), findsOneWidget);
    });

    testWidgets('ask before removing a saved exercise', (t) async {
      await app.workout.addSavedExercise(
        SavedExercise(
          id: 's',
          name: 'Bench',
          sets: sets,
          createdAt: DateTime(2026),
        ),
      );
      await app.pump(t, const WorkoutScreen());
      await t.longPress(find.text('Bench'));
      await t.pumpAndSettle();
      expect(app.workout.savedExercises, hasLength(1));
      await t.tap(find.text(en.cancel));
      await t.pumpAndSettle();
      expect(app.workout.savedExercises, hasLength(1));

      await t.longPress(find.text('Bench'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, en.delete));
      await t.pumpAndSettle();
      expect(app.workout.savedExercises, isEmpty);
    });
  });
}
