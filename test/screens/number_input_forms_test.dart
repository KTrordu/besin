import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/recipe.dart';
import 'package:kalori_takip/models/saved_food.dart';
import 'package:kalori_takip/screens/add_edit_meal_screen.dart';
import 'package:kalori_takip/screens/add_meal_group_screen.dart';
import 'package:kalori_takip/screens/recipe_edit_screen.dart';
import 'package:kalori_takip/screens/saved_food_edit_screen.dart';
import 'package:kalori_takip/screens/settings_screen.dart';
import 'package:kalori_takip/screens/use_recipe_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

Recipe _recipe(double quantity) => Recipe(
  id: 'r1',
  name: 'Granola',
  ingredients: [
    RecipeIngredient(
      id: 'i1',
      name: 'Oats',
      calories: 400,
      protein: 12,
      carbs: 60,
      fat: 8,
      quantity: quantity,
    ),
  ],
  createdAt: DateTime(2026),
);

void main() {
  late TestApp app;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    app = await TestApp.create();
  });

  // ── B-06: quantities must not be rounded ──────

  for (final quantity in [0.25, 0.125, 1 / 3]) {
    testWidgets('an untouched recipe keeps the quantity $quantity', (t) async {
      await app.open(
        t,
        Scaffold(body: UseRecipeSheet(recipe: _recipe(quantity))),
      );
      await t.tap(find.text(en.logRecipe));
      await t.pumpAndSettle();

      final meal = app.nutrition.currentDailyLog.meals.single;
      expect(meal.items.single.quantity, quantity);
      expect(meal.calories, 400 * quantity);
    });
  }

  testWidgets('an unreadable recipe quantity cannot be logged', (t) async {
    await app.open(t, Scaffold(body: UseRecipeSheet(recipe: _recipe(1))));
    await t.enterText(
      find.widgetWithText(TextField, en.quantityLabel),
      '1,2,3',
    );
    await t.pumpAndSettle();
    expect(find.text(en.invalidNumber), findsOneWidget);
    await t.tap(find.text(en.logRecipe));
    await t.pumpAndSettle();
    expect(app.nutrition.currentDailyLog.meals, isEmpty);
  });

  testWidgets('opening and saving a group item changes nothing', (t) async {
    const item = MealItem(
      id: 'a',
      name: 'Oats',
      calories: 389.456,
      protein: 13.15,
      carbs: 66.27,
      fat: 6.94,
      quantity: 0.25,
    );
    final meal = Meal.fromItems(
      id: 'm1',
      name: 'Breakfast bowl',
      items: const [item],
      timestamp: DateTime.now(),
      mealType: MealType.breakfast,
    );
    await app.nutrition.addMeal(meal);
    await app.open(t, AddMealGroupScreen(meal: meal));
    expect(find.textContaining('×0.25'), findsOneWidget);

    await t.tap(find.text('Oats'));
    await t.pumpAndSettle();
    expect(fieldText(t, en.quantityLabel), '0.25');
    await t.tap(find.text(en.save).last);
    await t.pumpAndSettle();
    await t.tap(find.text(en.save));
    await t.pumpAndSettle();

    final saved = app.nutrition.currentDailyLog.meals.single.items.single;
    expect(saved.toJson(), item.toJson());
  });

  testWidgets('opening and saving a recipe ingredient changes nothing', (
    t,
  ) async {
    final recipe = _recipe(0.75);
    await app.library.addRecipe(recipe);
    await app.open(t, RecipeEditScreen(recipe: recipe));
    expect(find.textContaining('×0.75'), findsOneWidget);

    await t.tap(find.text('Oats'));
    await t.pumpAndSettle();
    await t.tap(find.text(en.save).last);
    await t.pumpAndSettle();
    await t.tap(find.text(en.save));
    await t.pumpAndSettle();
    expect(app.library.recipes.single.toJson(), recipe.toJson());
  });

  testWidgets('a zero quantity is rejected instead of becoming 1', (t) async {
    await app.open(t, const AddMealGroupScreen());
    await t.tap(find.text(en.addItem));
    await t.pumpAndSettle();
    await t.enterText(field(en.mealName), 'Oats');
    await t.enterText(field(en.caloriesKcal), '100');
    await t.enterText(field(en.quantityLabel), '0');
    await t.tap(find.text(en.save));
    await t.pumpAndSettle();
    expect(find.text(en.invalidValue), findsOneWidget);
  });

  // ── B-04: comma as decimal separator ──────────

  testWidgets('the meal form accepts comma decimals', (t) async {
    await app.nutrition.addCustomNutrient('Fiber');
    await app.open(t, const AddEditMealScreen());
    await t.enterText(field(en.mealName), 'Yogurt');
    await t.enterText(field(en.caloriesKcal), '72,5');
    await t.enterText(field(en.proteinG), '3,25');
    await t.enterText(field(en.carbsG), '4.5');
    await t.enterText(field(en.fatG), ' 1,5 ');
    await t.enterText(field(en.extraNutrientG('Fiber')), '2,5');
    await t.tap(find.widgetWithText(FilledButton, en.add));
    await t.pumpAndSettle();

    final meal = app.nutrition.currentDailyLog.meals.single;
    expect(meal.calories, 72.5);
    expect(meal.protein, 3.25);
    expect(meal.carbs, 4.5);
    expect(meal.fat, 1.5);
    expect(meal.extraNutrients, {'Fiber': 2.5});
  });

  testWidgets('the meal form still rejects text that is not a number', (
    t,
  ) async {
    await app.open(t, const AddEditMealScreen());
    await t.enterText(field(en.mealName), 'Yogurt');
    await t.enterText(field(en.caloriesKcal), 'abc');
    await t.tap(find.widgetWithText(FilledButton, en.add));
    await t.pumpAndSettle();
    expect(find.text(en.invalidNumber), findsWidgets);
    expect(app.nutrition.currentDailyLog.meals, isEmpty);
  });

  testWidgets('fields scrolled out of view are still validated', (t) async {
    for (var i = 0; i < 20; i++) {
      await app.nutrition.addCustomNutrient('N$i');
    }
    await app.open(t, const AddEditMealScreen());
    t.view.physicalSize = const Size(800, 600);
    await t.pumpAndSettle();
    await t.enterText(field(en.mealName), 'Yogurt');
    await t.scrollUntilVisible(
      find.widgetWithText(FilledButton, en.add),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await t.tap(find.widgetWithText(FilledButton, en.add));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(app.nutrition.currentDailyLog.meals, isEmpty);
    expect(find.byType(AddEditMealScreen), findsOneWidget);
  });

  testWidgets('a saved food keeps comma decimals in custom nutrients', (
    t,
  ) async {
    await app.nutrition.addCustomNutrient('Fiber');
    await app.open(t, const SavedFoodEditScreen());
    await t.enterText(field(en.mealName), 'Bread');
    await t.enterText(field(en.caloriesKcal), '72,5');
    await t.enterText(field(en.extraNutrientG('Fiber')), '2,5');
    await t.tap(find.widgetWithText(FilledButton, en.add));
    await t.pumpAndSettle();
    final food = app.library.savedFoods.single;
    expect(food.calories, 72.5);
    expect(food.extraNutrients, {'Fiber': 2.5});
  });

  testWidgets('opening and saving a saved food changes nothing', (t) async {
    final food = SavedFood(
      id: 'f1',
      name: 'Bread',
      calories: 72.456,
      protein: 2.35,
      carbs: 12.75,
      fat: 0.85,
      createdAt: DateTime(2026),
    );
    await app.library.addSavedFood(food);
    await app.open(t, SavedFoodEditScreen(food: food));
    await t.tap(find.widgetWithText(FilledButton, en.save));
    await t.pumpAndSettle();
    expect(app.library.savedFoods.single.toJson(), food.toJson());
  });

  testWidgets('settings accept comma decimals for goals and weight', (t) async {
    await app.pump(t, const SettingsScreen());
    await t.enterText(field(en.calorieGoal), '2100,5');
    await t.enterText(field(en.proteinG), '120,5');
    await t.tap(find.text(en.saveGoals));
    await t.pump();
    expect(app.nutrition.defaultGoals.calories, 2100.5);
    expect(app.nutrition.defaultGoals.protein, 120.5);

    await t.enterText(field(en.todayWeight), '72,45');
    await t.tap(find.widgetWithText(FilledButton, en.save));
    await t.pump();
    expect(app.nutrition.weightLogs.single.weightKg, 72.45);
    await t.pump(const Duration(seconds: 3));
  });
}
