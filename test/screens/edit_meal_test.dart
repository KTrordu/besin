import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/saved_food.dart';
import 'package:kalori_takip/screens/add_edit_meal_screen.dart';
import 'package:kalori_takip/screens/saved_food_edit_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

/// Two eggs: stored values are totals (2 × 78 kcal).
Meal _eggs({bool favorite = false}) => Meal(
  id: 'm1',
  name: 'Egg',
  calories: 156,
  protein: 12.6,
  carbs: 1.2,
  fat: 10.6,
  timestamp: DateTime.now(),
  mealTime: const TimeOfDay(hour: 9, minute: 0),
  mealType: MealType.breakfast,
  isFavorite: favorite,
  quantity: 2,
  extraNutrients: const {'Fiber': 4, 'Iron': 3},
);

final _egg = SavedFood(
  id: 'f1',
  name: 'Egg',
  calories: 78,
  protein: 6.3,
  carbs: 0.6,
  fat: 5.3,
  barcode: '869000',
  extraNutrients: const {'Fiber': 2, 'Iron': 1.5},
  createdAt: DateTime(2026),
);

void main() {
  late TestApp app;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    app = await TestApp.create();
  });

  Meal logged() => app.nutrition.currentDailyLog.meals.single;

  Future<void> save(WidgetTester t) async {
    await t.tap(find.widgetWithText(FilledButton, en.save));
    await t.pumpAndSettle();
  }

  Future<void> add(WidgetTester t) async {
    await t.tap(find.widgetWithText(FilledButton, en.add));
    await t.pumpAndSettle();
  }

  // ── B-07 ──────────────────────────────────────

  testWidgets('editing the time of a favorite leaves the library alone', (
    t,
  ) async {
    await app.library.addSavedFood(_egg);
    final meal = _eggs(favorite: true);
    await app.nutrition.addMeal(meal);
    await app.open(t, AddEditMealScreen(meal: meal));

    await t.tap(find.text(en.mealTime));
    await t.pumpAndSettle();
    await t.tap(find.text('PM'));
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    await save(t);

    expect(logged().mealTime, const TimeOfDay(hour: 21, minute: 0));
    expect(logged().calories, 156);
    expect(app.library.savedFoods.single.toJson(), _egg.toJson());
  });

  testWidgets('marking an edited meal as favorite saves one serving', (
    t,
  ) async {
    await app.nutrition.addCustomNutrient('Fiber');
    final meal = _eggs();
    await app.nutrition.addMeal(meal);
    await app.open(t, AddEditMealScreen(meal: meal));
    await t.tap(find.byType(SwitchListTile));
    await t.pumpAndSettle();
    await save(t);

    final food = app.library.savedFoods.single;
    expect(food.calories, 78);
    expect(food.protein, 6.3);
    expect(food.carbs, 0.6);
    expect(food.fat, 5.3);
    expect(food.extraNutrients, {'Fiber': 2, 'Iron': 1.5});
    expect(logged().calories, 156);
    expect(logged().isFavorite, true);
  });

  testWidgets('picking another food while editing resets the quantity', (
    t,
  ) async {
    await app.library.addSavedFood(_egg);
    final meal = _eggs();
    await app.nutrition.addMeal(meal);
    await app.open(t, AddEditMealScreen(meal: meal));
    await t.tap(find.text(en.pickFromFoods));
    await t.pumpAndSettle();
    await t.tap(find.text(en.categoryGeneral));
    await t.pumpAndSettle();
    await t.tap(find.text('Egg').last);
    await t.pumpAndSettle();
    await t.tap(find.byType(SwitchListTile));
    await t.pumpAndSettle();
    await save(t);

    expect(logged().calories, 78);
    expect(logged().quantity, 1);
    expect(app.library.savedFoods.single.calories, 78);
  });

  // ── B-08 ──────────────────────────────────────

  testWidgets('hidden macros and nutrients survive editing a meal', (t) async {
    await app.nutrition.addCustomNutrient('Fiber'); // 'Iron' is not listed
    await app.nutrition.setTrackFat(false);
    final meal = _eggs();
    await app.nutrition.addMeal(meal);
    await app.open(t, AddEditMealScreen(meal: meal));
    expect(field(en.fatG), findsNothing);
    await t.enterText(field(en.caloriesKcal), '160');
    await save(t);

    expect(logged().calories, 160);
    expect(logged().fat, 10.6);
    expect(logged().extraNutrients, {'Fiber': 4, 'Iron': 3});
  });

  testWidgets('a nutrient the user clears is removed from the meal', (t) async {
    await app.nutrition.addCustomNutrient('Fiber');
    final meal = _eggs();
    await app.nutrition.addMeal(meal);
    await app.open(t, AddEditMealScreen(meal: meal));
    await t.enterText(field(en.extraNutrientG('Fiber')), '');
    await save(t);
    expect(logged().extraNutrients, {'Iron': 3});
  });

  testWidgets('unlisted nutrients survive editing a saved food', (t) async {
    await app.nutrition.addCustomNutrient('Fiber');
    await app.nutrition.setTrackFat(false);
    await app.library.addSavedFood(_egg);
    await app.open(t, SavedFoodEditScreen(food: _egg));
    await t.enterText(field(en.extraNutrientG('Fiber')), '');
    await save(t);
    final food = app.library.savedFoods.single;
    expect(food.fat, 5.3);
    expect(food.extraNutrients, {'Iron': 1.5});
  });

  testWidgets('hidden values of a picked food reach the new meal', (t) async {
    await app.nutrition.setTrackFat(false);
    await app.library.addSavedFood(_egg);
    await app.open(t, const AddEditMealScreen());
    await t.tap(find.text(en.pickFromFoods));
    await t.pumpAndSettle();
    await t.tap(find.text(en.categoryGeneral));
    await t.pumpAndSettle();
    await t.tap(find.text('Egg'));
    await t.pumpAndSettle();
    await t.enterText(field(en.quantityLabel), '2');
    await add(t);
    expect(logged().calories, 156);
    expect(logged().fat, 10.6);
    expect(logged().extraNutrients, {'Fiber': 4, 'Iron': 3});
  });

  // ── B-09 ──────────────────────────────────────

  testWidgets('custom nutrients are multiplied by the quantity', (t) async {
    await app.nutrition.addCustomNutrient('Fiber');
    await app.open(t, const AddEditMealScreen());
    await t.enterText(field(en.mealName), 'Apple');
    await t.enterText(field(en.quantityLabel), '2');
    await t.enterText(field(en.caloriesKcal), '95');
    await t.enterText(field(en.proteinG), '0');
    await t.enterText(field(en.carbsG), '25');
    await t.enterText(field(en.fatG), '0');
    await t.enterText(field(en.extraNutrientG('Fiber')), '5');
    await t.tap(find.byType(SwitchListTile));
    await t.pumpAndSettle();
    await add(t);

    expect(logged().extraNutrients, {'Fiber': 10});
    final food = app.library.savedFoods.single;
    expect(food.calories, 95);
    expect(food.extraNutrients, {'Fiber': 5});
  });

  // ── Barcode of a re-saved food ────────────────

  test('re-saving a food without a barcode keeps the old one', () async {
    await app.library.addSavedFood(_egg);
    await app.library.addSavedFood(
      SavedFood(
        id: 'f2',
        name: 'egg',
        calories: 80,
        protein: 6,
        carbs: 1,
        fat: 5,
        createdAt: DateTime(2026, 2),
      ),
    );
    final food = app.library.savedFoods.single;
    expect(food.calories, 80);
    expect(food.barcode, '869000');
  });
}
