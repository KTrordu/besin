import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/saved_food.dart';
import 'package:kalori_takip/screens/add_edit_meal_screen.dart';
import 'package:kalori_takip/screens/saved_food_edit_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

// B-37: a food with the name of a saved one replaced it without a word.

final _day = DateTime(2026, 12, 24);

final _oats = SavedFood(
  id: 'oats',
  name: 'Oats',
  calories: 370,
  protein: 13,
  carbs: 60,
  fat: 7,
  servingGrams: 100,
  createdAt: _day,
);

void main() {
  late TestApp app;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    app = await TestApp.create(clock: () => DateTime(2026, 12, 24, 10));
    await app.library.addSavedFood(_oats);
  });

  Future<void> tapText(WidgetTester t, String text) async {
    await t.ensureVisible(find.text(text).last);
    await t.pumpAndSettle();
    await t.tap(find.text(text).last);
    await t.pumpAndSettle();
  }

  Future<void> fill(WidgetTester t, {String calories = '150'}) async {
    await t.enterText(field(en.mealName), 'oats');
    await t.enterText(field(en.caloriesKcal), calories);
    for (final label in [en.proteinG, en.carbsG, en.fatG]) {
      await t.enterText(field(label), '1');
    }
    await t.pump(const Duration(seconds: 1));
  }

  void expectNothingSaved(WidgetTester t) {
    expect(app.library.savedFoods.single.toJson(), _oats.toJson());
    expect(app.nutrition.currentDailyLog.meals, isEmpty);
    expect(find.byType(AlertDialog), findsNothing);
    expect(fieldText(t, en.mealName), 'oats');
    expect(fieldText(t, en.caloriesKcal), '150');
  }

  final warning = find.text(en.replaceFoodTitle);

  testWidgets('a new meal marked as favorite asks before anything is saved', (
    t,
  ) async {
    await app.open(t, const AddEditMealScreen());
    await fill(t);
    await tapText(t, en.addToFavorites);
    await t.pump(const Duration(seconds: 1));

    await tapText(t, en.add);
    expect(warning, findsOneWidget);
    expect(app.nutrition.currentDailyLog.meals, isEmpty);
    await tapText(t, en.cancel);
    expectNothingSaved(t);

    // The draft is still there after closing the app.
    final reopened = await TestApp.create(
      clock: () => DateTime(2026, 12, 24, 10),
    );
    expect(reopened.drafts.unfinishedMeals(reopened.nutrition), hasLength(1));

    // The button still works, also after a tap next to the dialog.
    await tapText(t, en.add);
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    expectNothingSaved(t);

    await tapText(t, en.add);
    await tapText(t, en.replace);
    expect(app.nutrition.currentDailyLog.meals.single.calories, 150);
    expect(app.library.savedFoods.single.calories, 150);
    expect(app.library.savedFoods.single.id, 'oats');
    expect(find.byType(AddEditMealScreen), findsNothing);
  });

  testWidgets('saving to favorites only asks', (t) async {
    await app.open(t, const AddEditMealScreen());
    await fill(t);
    await tapText(t, en.saveToFavoritesOnly);
    expect(warning, findsOneWidget);
    await tapText(t, en.cancel);
    expectNothingSaved(t);
    await tapText(t, en.saveToFavoritesOnly);
    await tapText(t, en.replace);
    expect(app.library.savedFoods.single.calories, 150);
  });

  testWidgets('a new food in the library asks', (t) async {
    await app.open(t, const SavedFoodEditScreen());
    await fill(t);
    await tapText(t, en.add);
    expect(warning, findsOneWidget);
    await tapText(t, en.cancel);
    expectNothingSaved(t);
    await tapText(t, en.add);
    await tapText(t, en.replace);
    expect(app.library.savedFoods.single.calories, 150);
  });

  testWidgets('an edited meal that becomes a favorite asks', (t) async {
    final meal = Meal(
      id: 'm',
      name: 'Oats',
      calories: 300,
      protein: 1,
      carbs: 1,
      fat: 1,
      quantity: 2,
      timestamp: _day,
      mealType: MealType.breakfast,
    );
    await app.nutrition.addMeal(meal);
    await app.open(t, AddEditMealScreen(meal: meal));
    await tapText(t, en.addToFavorites);
    await tapText(t, en.save);
    expect(warning, findsOneWidget);
    await tapText(t, en.cancel);
    expect(app.library.savedFoods.single.toJson(), _oats.toJson());
    expect(app.nutrition.currentDailyLog.meals.single.toJson(), meal.toJson());
  });

  testWidgets('the same values do not ask', (t) async {
    // Three servings of a third: dividing the totals is not exact.
    final meal = Meal(
      id: 'm',
      name: 'Oats',
      calories: 370 * 0.3,
      protein: 13 * 0.3,
      carbs: 60 * 0.3,
      fat: 7 * 0.3,
      quantity: 0.3,
      servingGrams: 100,
      timestamp: _day,
      mealType: MealType.breakfast,
    );
    await app.nutrition.addMeal(meal);
    await app.open(t, AddEditMealScreen(meal: meal));
    await tapText(t, en.addToFavorites);
    await tapText(t, en.save);
    expect(warning, findsNothing);
    expect(app.nutrition.currentDailyLog.meals.single.isFavorite, isTrue);
  });

  testWidgets('a new name does not ask', (t) async {
    await app.open(t, const SavedFoodEditScreen());
    await fill(t);
    await t.enterText(field(en.mealName), 'Muesli');
    await tapText(t, en.add);
    expect(warning, findsNothing);
    expect(app.library.savedFoods, hasLength(2));
  });
}
