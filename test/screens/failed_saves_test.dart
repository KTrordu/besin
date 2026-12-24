import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/exercise_log.dart';
import 'package:kalori_takip/models/recipe.dart';
import 'package:kalori_takip/models/saved_food.dart';
import 'package:kalori_takip/screens/foods_screen.dart';
import 'package:kalori_takip/screens/settings_screen.dart';
import 'package:kalori_takip/screens/weight_history_screen.dart';
import 'package:kalori_takip/screens/workout_screen.dart';

import '../helpers/phone_prefs.dart';
import '../helpers/test_app.dart';

// B-32: the user is told when a change could not be saved.

final _now = DateTime(2026, 12, 24, 10);

void main() {
  late PhonePrefs prefs;
  late TestApp app;

  setUp(() async {
    prefs = PhonePrefs.install();
    app = await TestApp.create(clock: () => _now);
  });

  void failFromNowOn() => prefs.fails = (_) => true;

  Future<void> tap(WidgetTester t, Finder finder) async {
    await t.ensureVisible(finder);
    await t.pumpAndSettle();
    await t.tap(finder);
    await t.pumpAndSettle();
  }

  /// Checks for the warning and waits until it is gone.
  Future<void> expectWarning(WidgetTester t) async {
    expect(find.text(en.changeNotSaved), findsOneWidget);
    await t.pump(const Duration(seconds: 7));
    await t.pumpAndSettle();
    expect(find.text(en.changeNotSaved), findsNothing);
  }

  testWidgets('Today: water, workout type and cheat day', (t) async {
    await app.openDashboard(t);
    failFromNowOn();
    Future<void> expectWarningHere() async {
      expect(find.text(en.changeNotSaved), findsOneWidget);
      await t.pump(const Duration(seconds: 7));
      await settle(t);
      expect(find.text(en.changeNotSaved), findsNothing);
    }

    await tapOn(t, find.text('+250 ml'));
    expect(find.text('0 / 2000 ml'), findsOneWidget);
    await expectWarningHere();

    final chip = find.widgetWithText(ChoiceChip, en.workoutPush);
    await tapOn(t, chip);
    expect(t.widget<ChoiceChip>(chip).selected, isFalse);
    await expectWarningHere();

    final cheat = find.widgetWithText(SwitchListTile, en.cheatDay);
    await tapOn(t, cheat);
    expect(t.widget<SwitchListTile>(cheat).value, isFalse);
    await expectWarningHere();
  });

  testWidgets('Settings: goals, weight, switches and nutrients', (t) async {
    await app.nutrition.addCustomNutrient('Fiber');
    await app.pump(t, const SettingsScreen());
    failFromNowOn();

    await t.enterText(field(en.waterGoalMl), '1500');
    await t.enterText(field(en.calorieGoal), '1234');
    await tap(t, find.text(en.saveGoals));
    expect(app.nutrition.defaultGoals.calories, isNot(1234));
    // Kept, so that it can be tried again.
    expect(fieldText(t, en.calorieGoal), '1234');
    await expectWarning(t);

    await t.enterText(find.widgetWithText(TextField, en.todayWeight), '80');
    await tap(t, find.text(en.save));
    expect(app.nutrition.weightLogs, isEmpty);
    await expectWarning(t);

    for (final label in [
      en.showWorkoutTracking,
      en.protein,
      en.carbs,
      en.fat,
      en.calorieGoalLabel,
      en.proteinGoalLabel,
      en.carbsGoalLabel,
      en.fatGoalLabel,
    ]) {
      final tile = find.widgetWithText(SwitchListTile, label);
      final before = t.widget<SwitchListTile>(tile).value;
      await tap(t, tile);
      expect(t.widget<SwitchListTile>(tile).value, before, reason: label);
      await expectWarning(t);
    }

    await t.ensureVisible(find.byType(Slider));
    await t.pumpAndSettle();
    await t.drag(find.byType(Slider), const Offset(-300, 0));
    await t.pumpAndSettle();
    expect(t.widget<Slider>(find.byType(Slider)).value, 0.9);
    await expectWarning(t);

    await tap(
      t,
      find.descendant(
        of: find.widgetWithText(Chip, 'Fiber'),
        matching: find.byIcon(Icons.close),
      ),
    );
    expect(app.nutrition.customNutrients, ['Fiber']);
    await expectWarning(t);
  });

  testWidgets('goals that fail do not leave half of them saved', (t) async {
    await app.nutrition.addWater(250);
    await app.pump(t, const SettingsScreen());
    prefs.fails = (key) => key == 'daily_logs' || key == 'default_goals';
    await t.enterText(field(en.waterGoalMl), '1500');
    await t.enterText(field(en.calorieGoal), '1234');
    await tap(t, find.text(en.saveGoals));
    expect(app.nutrition.waterGoalMl, 2000);
    expect(app.nutrition.defaultGoals.calories, isNot(1234));
    await expectWarning(t);
  });

  testWidgets('Weight history: the dialog stays open with its entries', (
    t,
  ) async {
    await app.nutrition.saveWeight(80, day: DateTime(2026, 12, 20));
    await app.pump(t, const WeightHistoryScreen());
    failFromNowOn();

    await tap(t, find.text(en.addWeight));
    await t.enterText(field(en.bodyWeightKg), '81');
    await tap(t, find.text(en.save));
    expect(find.text(en.saveFailed), findsOneWidget);
    await tap(t, find.text('OK'));
    expect(fieldText(t, en.bodyWeightKg), '81');
    prefs.fails = (_) => false;
    await tap(t, find.text(en.save));
    expect(find.byType(AlertDialog), findsNothing);
    expect(app.nutrition.weightLogs, hasLength(2));

    failFromNowOn();
    await tap(t, find.byIcon(Icons.delete_outline).first);
    await tap(t, find.widgetWithText(FilledButton, en.delete));
    expect(find.text('81 kg'), findsOneWidget);
    await expectWarning(t);
  });

  testWidgets('Foods: categories, foods and recipes', (t) async {
    await app.library.addSavedFood(
      SavedFood(
        id: 'f',
        name: 'Oats',
        calories: 1,
        protein: 1,
        carbs: 1,
        fat: 1,
        createdAt: _now,
      ),
    );
    await app.library.addRecipe(
      Recipe(id: 'r', name: 'Soup', ingredients: const [], createdAt: _now),
    );
    await app.pump(t, const FoodsScreen());
    failFromNowOn();

    await tap(t, find.text(en.addCategory));
    await t.enterText(find.byType(TextField), 'Drinks');
    await tap(t, find.text(en.save));
    expect(find.text('Drinks'), findsNothing);
    await expectWarning(t);

    await tap(t, find.byIcon(Icons.delete_outline).first);
    await tap(t, find.widgetWithText(FilledButton, en.delete));
    expect(find.text('Oats'), findsOneWidget);
    await expectWarning(t);

    // A snack bar would be hidden behind the sheet.
    await tap(t, find.text(en.categoryOrder));
    await tap(t, find.text(en.alphabeticalOrder));
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(en.changeNotSaved),
      ),
      findsOneWidget,
    );
    await tap(t, find.text('OK'));
    Navigator.of(t.element(find.text(en.alphabeticalOrder))).pop();
    await t.pumpAndSettle();

    await tap(t, find.text(en.foodsRecipesTab));
    await tap(t, find.text(en.delete));
    await tap(t, find.widgetWithText(FilledButton, en.delete));
    expect(find.text('Soup'), findsOneWidget);
    await expectWarning(t);
  });

  testWidgets('Workout: exercises, sets and templates', (t) async {
    await app.workout.addEntry(
      ExerciseEntry(
        id: 'e',
        name: 'Squat',
        sets: const [ExerciseSet(reps: 5, weightKg: 100)],
        timestamp: _now,
      ),
    );
    await app.workout.addSavedExercise(
      SavedExercise(id: 't', name: 'Bench', sets: const [], createdAt: _now),
    );
    await app.pump(t, const WorkoutScreen());
    failFromNowOn();

    await tap(t, find.text('Bench'));
    expect(app.workout.currentEntries, hasLength(1));
    await expectWarning(t);

    await tap(t, find.byIcon(Icons.close));
    expect(app.workout.currentEntries.single.sets, hasLength(1));
    await expectWarning(t);

    await tap(t, find.byTooltip(en.saveExerciseTooltip));
    expect(find.text(en.exerciseSavedSnack), findsNothing);
    expect(app.workout.savedExercises, hasLength(1));
    await expectWarning(t);

    await tap(t, find.byIcon(Icons.delete_outline));
    await tap(t, find.widgetWithText(FilledButton, en.delete));
    expect(app.workout.currentEntries, hasLength(1));
    await expectWarning(t);

    await tap(t, find.text(en.addSet));
    await t.enterText(field(en.reps), '3');
    await tap(t, find.text(en.add));
    expect(app.workout.currentEntries.single.sets, hasLength(1));
    await expectWarning(t);

    await tap(t, find.text(en.addExercise));
    await t.enterText(field(en.exerciseName), 'Row');
    await t.enterText(field(en.reps), '3');
    await tap(t, find.text(en.add));
    expect(app.workout.currentEntries, hasLength(1));
    await expectWarning(t);

    await t.longPress(find.text('Bench'));
    await t.pumpAndSettle();
    await tap(t, find.widgetWithText(FilledButton, en.delete));
    expect(app.workout.savedExercises, hasLength(1));
    await expectWarning(t);
  });
}
