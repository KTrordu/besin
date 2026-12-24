import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/daily_log.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/recipe.dart';
import 'package:kalori_takip/screens/add_edit_meal_screen.dart';
import 'package:kalori_takip/screens/add_meal_group_screen.dart';
import 'package:kalori_takip/screens/use_recipe_sheet.dart';
import 'package:kalori_takip/widgets/remaining_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

final _now = DateTime(2026, 6, 10, 12);
final _yesterday = DateTime(2026, 6, 9);

Meal _meal(String id, double calories, {double protein = 0}) => Meal(
  id: id,
  name: 'Soup $id',
  calories: calories,
  protein: protein,
  carbs: 0,
  fat: 0,
  timestamp: _now,
  mealType: MealType.dinner,
);

MealItem _item(String id, double calories, {double quantity = 1}) => MealItem(
  id: id,
  name: 'Food $id',
  calories: calories,
  protein: 0,
  carbs: 0,
  fat: 0,
  quantity: quantity,
);

final _recipe = Recipe(
  id: 'r',
  name: 'Porridge',
  ingredients: const [
    RecipeIngredient(
      id: 'i',
      name: 'Oats',
      calories: 300,
      protein: 10,
      carbs: 50,
      fat: 5,
      quantity: 2,
    ),
  ],
  createdAt: _now,
);

/// The texts of one line of the card on top: 'now' or 'after'.
List<String> _line(WidgetTester t, String which) => [
  for (final text in t.widgetList<Text>(
    find.descendant(
      of: find.descendant(
        of: find.byType(RemainingCard).last,
        matching: find.byKey(ValueKey('remaining_$which')),
      ),
      matching: find.byType(Text),
    ),
  ))
    text.data!,
];

void main() {
  late TestApp app;

  // Default goals: 2000 kcal, 150 g protein, 250 g carbs, 65 g fat.
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    app = await TestApp.create(clock: () => _now);
  });

  String now(WidgetTester t) => _line(t, 'now')[1];
  String after(WidgetTester t) => _line(t, 'after')[1];

  testWidgets('a new food counts times its quantity', (t) async {
    await app.nutrition.addMeal(_meal('a', 500));
    await app.open(t, const AddEditMealScreen());
    expect(after(t), '1500 kcal');
    await t.enterText(field(en.caloriesKcal), '300');
    await t.enterText(field(en.proteinG), '12,5');
    await t.enterText(field(en.quantityLabel), '2');
    await t.pump();
    expect(_line(t, 'now'), [
      en.remainingNow,
      '1500 kcal',
      'P 150 g',
      'C 250 g',
      'F 65 g',
    ]);
    expect(_line(t, 'after'), [
      en.remainingAfter,
      '900 kcal',
      'P 125 g',
      'C 250 g',
      'F 65 g',
    ]);
  });

  testWidgets('empty and invalid fields count as 0', (t) async {
    await app.open(t, const AddEditMealScreen());
    for (final text in ['', 'abc', '-50']) {
      await t.enterText(field(en.caloriesKcal), text);
      await t.pump();
      expect(after(t), '2000 kcal');
    }
    await t.enterText(field(en.caloriesKcal), '100');
    await t.enterText(field(en.quantityLabel), '');
    await t.pump();
    expect(after(t), '2000 kcal');
  });

  testWidgets('an empty quantity in a group counts as 1, as when saving', (
    t,
  ) async {
    await app.open(t, const AddMealGroupScreen(initialName: 'Lunch'));
    await t.tap(find.text(en.addItem));
    await t.pumpAndSettle();
    await t.enterText(field(en.mealName), 'Rice');
    await t.enterText(field(en.caloriesKcal), '300');
    await t.enterText(field(en.quantityLabel), '');
    await t.pump();
    expect(after(t), '1700 kcal');
    await t.enterText(field(en.quantityLabel), 'abc');
    await t.pump();
    expect(after(t), '2000 kcal');
    await t.enterText(field(en.quantityLabel), '');
    await t.tap(find.text(en.save));
    await t.pumpAndSettle();
    expect(after(t), '1700 kcal');
  });

  testWidgets('editing does not count the old value twice', (t) async {
    final meal = _meal('a', 600).copyWith(quantity: 2);
    await app.nutrition.addMeal(meal);
    await app.nutrition.addMeal(_meal('b', 400));
    await app.open(t, AddEditMealScreen(meal: meal));
    expect(now(t), '1600 kcal');
    expect(after(t), '1000 kcal'); // 600 is the total, not 600 x 2
    await t.enterText(field(en.caloriesKcal), '700');
    await t.pump();
    expect(now(t), '1600 kcal');
    expect(after(t), '900 kcal');
  });

  testWidgets('a second food in a group also counts the first', (t) async {
    await app.nutrition.addMeal(_meal('a', 500));
    await app.open(
      t,
      AddMealGroupScreen(initialItems: [_item('1', 200, quantity: 2)]),
    );
    expect(now(t), '1500 kcal');
    expect(after(t), '1100 kcal');

    await t.tap(find.text(en.addItem));
    await t.pumpAndSettle();
    await t.enterText(field(en.caloriesKcal), '50');
    await t.enterText(field(en.quantityLabel), '3');
    await t.pump();
    expect(now(t), '1100 kcal');
    expect(after(t), '950 kcal');
  });

  testWidgets('a food edited inside a logged group counts once', (t) async {
    final group = Meal.fromItems(
      id: 'g',
      name: 'Lunch',
      items: [_item('1', 200), _item('2', 300)],
      timestamp: _now,
      mealType: MealType.lunch,
    );
    await app.nutrition.addMeal(group);
    await app.open(t, AddMealGroupScreen(meal: group));
    expect(now(t), '2000 kcal');
    expect(after(t), '1500 kcal');

    await t.tap(find.text('Food 1'));
    await t.pumpAndSettle();
    expect(now(t), '1700 kcal');
    expect(after(t), '1500 kcal');
  });

  testWidgets('a recipe counts the chosen quantities', (t) async {
    await app.open(t, Scaffold(body: UseRecipeSheet(recipe: _recipe)));
    expect(after(t), '1400 kcal');
    await t.enterText(
      find.widgetWithText(TextField, en.quantityLabel),
      '0,5',
    );
    await t.pump();
    expect(_line(t, 'after'), [
      en.remainingAfter,
      '1850 kcal',
      'P 145 g',
      'C 225 g',
      'F 62.5 g',
    ]);
  });

  testWidgets('a past day uses its own goals and stays the reference', (
    t,
  ) async {
    await app.nutrition.addMeal(_meal('a', 500), day: _yesterday);
    await app.nutrition.updateDefaultGoals(
      const DailyGoals(calories: 3000, protein: 1, carbs: 1, fat: 1),
    );
    app.nutrition.selectDate(_yesterday);
    await app.open(t, const AddEditMealScreen());
    expect(now(t), '1500 kcal');
    app.nutrition.selectDate(_now);
    await t.pump();
    expect(now(t), '1500 kcal');

    // Without a record the default goals apply.
    Navigator.of(t.element(find.byType(RemainingCard))).pop();
    await t.pumpAndSettle();
    await app.open(t, const AddEditMealScreen());
    expect(now(t), '3000 kcal');
  });

  testWidgets('going over a goal is shown in the error colour', (t) async {
    await app.nutrition.addMeal(_meal('a', 1900));
    await app.open(t, const AddEditMealScreen());
    await t.enterText(field(en.caloriesKcal), '350');
    await t.pump();
    expect(after(t), en.amountOver('250 kcal'));
    final error = Theme.of(
      t.element(find.byType(RemainingCard)),
    ).colorScheme.error;
    Color? colorOf(String text) => t.widget<Text>(find.text(text)).style?.color;
    expect(colorOf(en.amountOver('250 kcal')), error);
    expect(colorOf('100 kcal'), isNot(error));
  });

  testWidgets('macros that are not tracked are left out', (t) async {
    await app.nutrition.setTrackCarbs(false);
    await app.nutrition.setTrackFat(false);
    await app.open(t, const AddEditMealScreen());
    expect(_line(t, 'now'), [en.remainingNow, '2000 kcal', 'P 150 g']);
  });

  testWidgets('a cheat day hides the card', (t) async {
    await app.nutrition.updateCheatDay(true);
    await app.open(t, const AddEditMealScreen());
    expect(find.text(en.remainingNow), findsNothing);
  });

  group('stays visible on a small phone with the keyboard open', () {
    Future<void> shrink(WidgetTester t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.viewInsets = const FakeViewPadding(bottom: 260);
      t.view.padding = const FakeViewPadding(top: 24);
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpAndSettle();
    }

    void expectVisible(WidgetTester t) {
      expect(t.takeException(), isNull);
      final rect = t.getRect(find.byType(RemainingCard).last);
      expect(rect.top, greaterThanOrEqualTo(24));
      expect(rect.bottom, lessThanOrEqualTo(568 - 260));
      expect(rect.height, greaterThan(0));
    }

    /// Scrolls the form on top to its end.
    Future<void> scroll(WidgetTester t) async {
      await t.drag(find.byType(Scrollable).last, const Offset(0, -60));
      await t.pumpAndSettle();
    }

    setUp(() => app.nutrition.addMeal(_meal('a', 5000, protein: 500)));

    testWidgets('single food', (t) async {
      await app.open(t, const AddEditMealScreen());
      await shrink(t);
      expectVisible(t);
      await t.drag(find.byType(SingleChildScrollView), const Offset(0, -400));
      await t.pumpAndSettle();
      expectVisible(t);
    });

    testWidgets('meal group and its food form', (t) async {
      await app.open(t, const AddMealGroupScreen());
      await t.tap(find.text(en.addItem));
      await t.pumpAndSettle();
      await shrink(t);
      expectVisible(t);
      await scroll(t);
      expectVisible(t);
      Navigator.of(t.element(find.byType(RemainingCard).last)).pop();
      await t.pumpAndSettle();
      expectVisible(t);
    });

    testWidgets('recipe', (t) async {
      await app.pump(
        t,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showUseRecipeSheet(context, _recipe),
            child: const Text('open'),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await shrink(t);
      expectVisible(t);
    });
  });
}
