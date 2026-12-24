import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/cooked_dish.dart';
import 'package:kalori_takip/models/form_draft.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/recipe.dart';
import 'package:kalori_takip/models/vessel.dart';
import 'package:kalori_takip/screens/add_edit_meal_screen.dart';
import 'package:kalori_takip/screens/add_meal_group_screen.dart';
import 'package:kalori_takip/screens/cook_recipe_screen.dart';
import 'package:kalori_takip/screens/eat_dish_sheet.dart';
import 'package:kalori_takip/screens/foods_screen.dart';
import 'package:kalori_takip/screens/vessels_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/phone_prefs.dart';
import '../helpers/test_app.dart';

final _now = DateTime(2026, 6, 2, 12);
const _pot = Vessel(id: 'v', name: 'Pot', grams: 900);

/// 1200 kcal: 200 g of meat (800) and one serving of beans (400).
Recipe _recipe({double? servings}) => Recipe(
  id: 'r',
  name: 'Stew',
  servings: servings,
  ingredients: const [
    RecipeIngredient(
      id: 'i1',
      name: 'Meat',
      calories: 400,
      protein: 40,
      carbs: 0,
      fat: 20,
      quantity: 2,
      servingGrams: 100,
    ),
    RecipeIngredient(
      id: 'i2',
      name: 'Beans',
      calories: 400,
      protein: 20,
      carbs: 60,
      fat: 2,
    ),
  ],
  createdAt: _now,
);

CookedDish _dish({double? grams, double? bowls}) => CookedDish(
  id: 'd',
  name: 'Stew',
  ingredients: _recipe().ingredients,
  cookedAt: _now,
  weight: grams == null ? null : (grams: grams, part: 1),
  bowls: bowls,
);

Finder _text(String label) => find.widgetWithText(TextField, label);
String _valueOf(WidgetTester t, String label) =>
    t.widget<TextField>(_text(label)).controller!.text;

void main() {
  late TestApp app;
  late PhonePrefs prefs;

  setUp(() async {
    prefs = PhonePrefs.install();
    app = await TestApp.create(clock: () => _now);
  });

  List<Meal> meals() => app.nutrition.currentDailyLog.meals;
  Matcher near(double value) => closeTo(value, 1e-6);

  Future<void> tap(WidgetTester t, Finder finder) async {
    await t.ensureVisible(finder);
    await t.pumpAndSettle();
    await t.tap(finder);
    await t.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester t, String text) =>
      tap(t, find.text(text).last);

  Future<void> enter(WidgetTester t, String label, String text) async {
    await t.enterText(_text(label), text);
    await t.pumpAndSettle();
  }

  Future<void> choosePot(WidgetTester t) async {
    await tap(t, find.byType(DropdownButtonFormField<String?>));
    await tapText(t, 'Pot · 900 g');
  }

  Future<void> openDishes(WidgetTester t) async {
    await app.open(t, const FoodsScreen());
    await tapText(t, en.dishes);
  }

  FilledButton button(WidgetTester t, String label) => t.widget<FilledButton>(
    find.ancestor(
      of: find.text(label),
      matching: find.byWidgetPredicate((w) => w is FilledButton),
    ),
  );

  testWidgets('cook, eat, weigh again, eat and finish', (t) async {
    await app.library.saveVessel(_pot);
    await app.library.addRecipe(_recipe());
    await app.open(t, const FoodsScreen());
    await tapText(t, en.foodsRecipesTab);
    await tapText(t, en.cookRecipe);
    await choosePot(t);
    await enter(t, en.scaleTotal, '3300');
    expect(find.text(en.netResult('2400')), findsOneWidget);
    await tapText(t, en.save);
    expect(app.library.dishes.single.weight, (grams: 2400.0, part: 1.0));

    await tapText(t, en.dishes);
    expect(find.textContaining('1200 kcal · 2400 g'), findsOneWidget);
    await tapText(t, en.eatDish);
    await enter(t, en.netGrams, '300');
    expect(find.text('150 kcal · 300 g'), findsOneWidget);
    await tapText(t, en.logRecipe);
    expect(meals().single.calories, near(150));
    expect(meals().single.items, hasLength(2));
    expect(find.textContaining('1050 kcal · 2100 g'), findsOneWidget);

    await tapText(t, en.reweighDish);
    await choosePot(t);
    await enter(t, en.scaleTotal, '2900');
    await tapText(t, en.save);
    expect(find.textContaining('1050 kcal · 2000 g'), findsOneWidget);

    await tapText(t, en.eatDish);
    await enter(t, en.netGrams, '200');
    await tapText(t, en.logRecipe);
    expect(meals().last.calories, near(105));
    expect(meals().first.calories, near(150));
    expect(find.textContaining('945 kcal · 1800 g'), findsOneWidget);

    final before = [for (final m in meals()) m.toJson()];
    await tapText(t, en.finishDish);
    expect(find.text(en.eatDish), findsNothing);
    await tapText(t, en.undo);
    expect(find.text(en.eatDish), findsOneWidget);
    await tapText(t, en.finishDish);
    // Also after the message is gone.
    await t.pump(const Duration(seconds: 7));
    await t.pumpAndSettle();
    await tapText(t, '${en.finishedDishes} (1)');
    await tap(t, find.byTooltip(en.undo));
    expect(app.library.dishes.single.isFinished, isFalse);
    expect([for (final m in meals()) m.toJson()], before);
  });

  testWidgets('cooking copies the amounts of the day', (t) async {
    await app.library.addRecipe(_recipe(servings: 4));
    await app.open(t, CookRecipeScreen(recipe: _recipe(servings: 4)));
    expect(_valueOf(t, en.bowlsMade), '4');
    await enter(t, en.amountG, '300');
    await tapText(t, en.save);
    final dish = app.library.dishes.single;
    expect(dish.totalCalories, near(1600));
    expect(dish.weight, isNull);
    expect(dish.bowls, 4);
    expect(app.library.recipes.single.totalCalories, 1200);
    await app.library.deleteRecipe('r');
    expect(app.library.dishes.single.ingredients, hasLength(2));
  });

  testWidgets('weight and bowls can stay empty and follow later', (t) async {
    await app.open(t, CookRecipeScreen(recipe: _recipe()));
    await tapText(t, en.save);
    expect(app.library.dishes.single.weight, isNull);
    expect(app.library.dishes.single.bowls, isNull);

    await openDishes(t);
    await tapText(t, en.eatDish);
    expect(find.text(en.gramsNeedWeight), findsOneWidget);
    final grams = t.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, en.byGrams),
    );
    expect(grams.onSelected, isNull);
    await tapText(t, '1/2');
    await tapText(t, en.logRecipe);
    expect(meals().single.calories, near(600));

    await tap(t, find.byIcon(Icons.more_vert));
    await tapText(t, en.bowlsMade);
    await enter(t, en.bowlsMade, '6');
    await tapText(t, en.save);
    // Weighed after half was eaten: it is the weight of the other half.
    await tapText(t, en.weighDish);
    await enter(t, en.netGrams, '1000');
    await tapText(t, en.save);
    expect(find.textContaining('600 kcal · 1000 g · 3 bowls'), findsOneWidget);
  });

  testWidgets('a cooking form that is left stays as a draft', (t) async {
    await app.library.saveVessel(_pot);
    await app.library.addRecipe(_recipe());
    await app.open(t, CookRecipeScreen(recipe: _recipe()));
    await enter(t, en.amountG, '300');
    await choosePot(t);
    await enter(t, en.scaleTotal, '3300');
    await enter(t, en.bowlsMade, '5');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(app.library.dishes, isEmpty);

    await t.pumpWidget(const SizedBox());
    SharedPreferences.resetStatic();
    app = await TestApp.create(clock: () => _now);
    await app.open(t, CookRecipeScreen(recipe: _recipe()));
    expect(find.text(en.draftRestored), findsOneWidget);
    expect(_valueOf(t, en.amountG), '300');
    expect(_valueOf(t, en.scaleTotal), '3300');
    await tapText(t, en.save);
    final dish = app.library.dishes.single;
    expect(dish.weight!.grams, 2400);
    expect(dish.bowls, 5);
    expect(app.drafts[draftKey(DraftKind.cook, recordId: 'r')], isNull);
  });

  testWidgets('a dish that cannot be stored keeps the form open', (t) async {
    await app.open(t, CookRecipeScreen(recipe: _recipe()));
    prefs.fails = (key) => key == 'cooked_dishes';
    await tapText(t, en.save);
    expect(find.text(en.saveFailed), findsOneWidget);
    expect(app.library.dishes, isEmpty);
    await tapText(t, 'OK');
    prefs.fails = (_) => false;
    await tapText(t, en.save);
    expect(app.library.dishes, hasLength(1));
  });

  testWidgets('eating by the bowl and the strip of what is left', (t) async {
    await app.library.addDish(_dish(bowls: 6));
    await app.open(t, Scaffold(body: EatDishSheet(dish: _dish(bowls: 6))));
    expect(_valueOf(t, en.bowlsEaten), '1');
    await enter(t, en.bowlsEaten, '1.5');
    final goal = app.nutrition.defaultGoals.calories;
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('remaining_after')),
        matching: find.text('${(goal - 300).toStringAsFixed(0)} kcal'),
      ),
      findsOneWidget,
    );
    await tapText(t, en.logRecipe);
    expect(meals().single.calories, near(300));
    expect(meals().single.cooked!.part, near(0.25));
  });

  testWidgets('more than is left warns and can add the rest', (t) async {
    await app.library.addDish(_dish(grams: 2400));
    await app.open(t, Scaffold(body: EatDishSheet(dish: _dish(grams: 2400))));
    await enter(t, en.netGrams, '2500');
    expect(find.text(en.moreThanLeft('1200 kcal · 2400 g')), findsOneWidget);
    await tapText(t, en.logRecipe);
    await tapText(t, en.cancel);
    expect(meals(), isEmpty);
    await tapText(t, en.logRecipe);
    await tapText(t, en.addAllLeft);
    expect(meals().single.calories, near(1200));
    expect(app.nutrition.partLeftOf('d'), 0);
  });

  testWidgets('the grams shown as left are all of it', (t) async {
    // 1000.4 g are shown as 1000 g.
    await app.library.addDish(_dish(grams: 1000.4));
    await app.open(t, Scaffold(body: EatDishSheet(dish: _dish(grams: 1000.4))));
    await enter(t, en.netGrams, '1000');
    await tapText(t, en.logRecipe);
    expect(app.nutrition.partLeftOf('d'), 0);
  });

  testWidgets('the draft of an unfinished meal goes on from Today', (t) async {
    await app.library.addDish(_dish(grams: 2400));
    await app.open(t, Scaffold(body: EatDishSheet(dish: _dish(grams: 2400))));
    await enter(t, en.netGrams, '300');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await app.openDashboard(t);
    await tapOn(t, find.text(en.continueDraft));
    expect(_valueOf(t, en.netGrams), '300');
    await tapOn(t, find.text(en.logRecipe));
    expect(meals().single.calories, near(150));
    expect(app.drafts.unfinishedMeals(app.nutrition), isEmpty);
  });

  testWidgets('looking at the shares leaves no unfinished meal', (t) async {
    await app.library.addDish(_dish(grams: 2400));
    await app.open(t, Scaffold(body: EatDishSheet(dish: _dish(grams: 2400))));
    await tapText(t, en.byShare);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(app.drafts.unfinishedMeals(app.nutrition), isEmpty);
  });

  testWidgets('dishes are in the add menu while something is left', (t) async {
    await app.library.addDish(_dish(grams: 2400));
    await app.openDashboard(t);
    await t.tap(find.text(en.addMeal));
    await settle(t);
    await t.tap(find.text(en.dishes));
    await settle(t);
    expect(find.textContaining('1200 kcal · 2400 g'), findsOneWidget);
    await t.tap(find.text('Stew'));
    await settle(t);
    await tapOn(t, find.text(en.byShare));
    await tapOn(t, find.text(en.wholeRecipe));
    await tapOn(t, find.text(en.logRecipe));
    expect(meals().single.calories, near(1200));
    await t.tap(find.text(en.addMeal));
    await settle(t);
    expect(find.text(en.quickAddFood), findsOneWidget);
    expect(find.text(en.dishes), findsNothing);
  });

  testWidgets('a copy says when it could not be taken from the dish', (
    t,
  ) async {
    await app.library.addDish(_dish(grams: 2400));
    await app.nutrition.addMeal(
      Meal.fromItems(
        id: 'a',
        name: 'Stew',
        items: _dish().itemsOf(0.6, idPrefix: 'a'),
        timestamp: _now,
        mealType: MealType.lunch,
        cooked: (dishId: 'd', part: 0.6),
      ),
    );
    await app.openDashboard(t);
    await tapOn(t, find.byIcon(Icons.more_vert));
    await t.tap(find.text(en.copy));
    await settle(t);
    await t.tap(find.text('OK'));
    await settle(t);
    expect(find.textContaining(en.copiedWithoutDish), findsOneWidget);
    expect(meals(), hasLength(2));
    expect(meals().last.cooked, isNull);
    await t.tap(find.text(en.undo));
    await settle(t);
    expect(meals().single.id, 'a');
    expect(app.nutrition.partLeftOf('d'), near(0.4));
  });

  testWidgets('editing a linked meal keeps its part', (t) async {
    await app.library.addDish(_dish(grams: 2400));
    final meal = Meal.fromItems(
      id: 'a',
      name: 'Stew',
      items: _dish().itemsOf(0.5, idPrefix: 'a'),
      timestamp: _now,
      mealType: MealType.lunch,
      cooked: (dishId: 'd', part: 0.5),
    );
    await app.nutrition.addMeal(meal);
    await app.open(t, AddMealGroupScreen(meal: meal));
    expect(find.text(en.linkedMealNote('Stew')), findsOneWidget);
    await tap(t, find.byIcon(Icons.close).first);
    await tapText(t, en.save);
    expect(meals().single.calories, near(200));
    expect(meals().single.cooked, meal.cooked);
    expect(app.nutrition.partLeftOf('d'), near(0.5));
  });

  testWidgets('vessels are added, changed and deleted', (t) async {
    await app.library.addDish(_dish(grams: 2400));
    await app.open(t, const VesselsScreen());
    await tapText(t, en.addVessel);
    await enter(t, en.vesselName, 'Pot');
    await tapText(t, en.save);
    expect(app.library.vessels, isEmpty);
    await enter(t, en.vesselWeight, '900,5');
    await tapText(t, en.save);
    expect(app.library.vessels.single.grams, 900.5);
    await tapText(t, 'Pot');
    await enter(t, en.vesselWeight, '950');
    await tapText(t, en.save);
    expect(app.library.vessels.single.grams, 950);
    await tap(t, find.byTooltip(en.delete));
    await tapText(t, en.delete);
    expect(app.library.vessels, isEmpty);
    expect(app.library.dishes.single.weight!.grams, 2400);
  });

  testWidgets('a total below the empty weight is refused', (t) async {
    await app.library.saveVessel(_pot);
    await app.open(t, CookRecipeScreen(recipe: _recipe()));
    await choosePot(t);
    await enter(t, en.scaleTotal, '900');
    expect(find.text(en.belowVessel('900')), findsOneWidget);
    expect(button(t, en.save).onPressed, isNull);
  });

  testWidgets('the scale difference fills in grams both ways', (t) async {
    await app.library.addDish(_dish(grams: 2400));
    await app.open(t, Scaffold(body: EatDishSheet(dish: _dish(grams: 2400))));
    await tap(t, find.byTooltip(en.scaleDifference));
    // Taken from the pot.
    await enter(t, en.scaleBefore, '3300');
    await enter(t, en.scaleAfter, '3000');
    expect(find.text(en.differenceResult('300')), findsOneWidget);
    await tapText(t, en.useDifference);
    expect(_valueOf(t, en.netGrams), '300');

    await t.pumpWidget(const SizedBox());
    // Added to the bowl, in the form of an ingredient.
    await app.open(t, CookRecipeScreen(recipe: _recipe()));
    await tap(t, find.byTooltip(en.scaleDifference));
    await enter(t, en.scaleBefore, '120');
    await enter(t, en.scaleAfter, '370');
    await tapText(t, en.useDifference);
    expect(_valueOf(t, en.amountG), '250');
    expect(find.text('1000 kcal'), findsOneWidget);
  });

  testWidgets('the scale difference works for a single food', (t) async {
    final meal = Meal(
      id: 'a',
      name: 'Rice',
      calories: 100,
      protein: 1,
      carbs: 1,
      fat: 1,
      timestamp: _now,
      mealType: MealType.lunch,
      servingGrams: 100,
    );
    await app.nutrition.addMeal(meal);
    await app.open(t, AddEditMealScreen(meal: meal));
    await tap(t, find.byTooltip(en.scaleDifference));
    await enter(t, en.scaleBefore, '500');
    await enter(t, en.scaleAfter, '350');
    await tapText(t, en.useDifference);
    await tapText(t, en.save);
    expect(meals().single.quantity, near(1.5));
    expect(meals().single.calories, near(150));
  });

  testWidgets('deleting a dish forgets its unfinished meal', (t) async {
    await app.library.addDish(_dish(grams: 2400));
    await app.drafts.save(
      DraftKind.dishMeal,
      day: DateTime(2026, 6, 2),
      recordId: 'd',
      newId: 'n',
      state: const {'name': 'Stew'},
    );
    await openDishes(t);
    await tap(t, find.byIcon(Icons.more_vert));
    await tapText(t, en.delete);
    await tapText(t, en.delete);
    expect(app.library.dishes, isEmpty);
    expect(app.drafts.unfinishedMeals(app.nutrition), isEmpty);
  });
}
