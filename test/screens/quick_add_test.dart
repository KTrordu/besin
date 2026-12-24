import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/l10n/app_l10n_ext.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/recipe.dart';
import 'package:kalori_takip/models/saved_food.dart';
import 'package:kalori_takip/screens/add_edit_meal_screen.dart';
import 'package:kalori_takip/screens/add_meal_group_screen.dart';
import 'package:kalori_takip/screens/dashboard_screen.dart';
import 'package:kalori_takip/screens/recipe_edit_screen.dart';
import 'package:kalori_takip/screens/use_recipe_sheet.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

final _today = DateTime(2026, 6, 10);
final _yesterday = DateTime(2026, 6, 9);

class _Storage extends StorageService {
  bool failing = false;

  @override
  Future<bool> writeValue(String key, Object value) async =>
      failing ? false : super.writeValue(key, value);
}

SavedFood _food(String name, {double? servingGrams = 100}) => SavedFood(
  id: 'f_$name',
  name: name,
  calories: 250,
  protein: 10,
  carbs: 40,
  fat: 5,
  servingGrams: servingGrams,
  createdAt: _today,
);

/// 150 g of something with 250 kcal per 100 g.
Meal _meal(String name, {String id = 'm'}) => Meal(
  id: id,
  name: name,
  calories: 375,
  protein: 15,
  carbs: 60,
  fat: 7.5,
  quantity: 1.5,
  servingGrams: 100,
  isFavorite: true,
  barcode: '111',
  extraNutrients: const {'Fiber': 3},
  timestamp: _yesterday,
  mealTime: const TimeOfDay(hour: 19, minute: 30),
  mealType: MealType.extra,
);

final _group = Meal.fromItems(
  id: 'g',
  name: 'Plate',
  items: const [
    MealItem(
      id: 'i1',
      name: 'Rice',
      calories: 130,
      protein: 3,
      carbs: 28,
      fat: 0,
      quantity: 2,
      servingGrams: 100,
      extraNutrients: {'Fiber': 1},
    ),
    MealItem(
      id: 'i2',
      name: 'Beans',
      calories: 90,
      protein: 6,
      carbs: 15,
      fat: 1,
    ),
  ],
  timestamp: _yesterday,
  mealTime: const TimeOfDay(hour: 13, minute: 5),
  mealType: MealType.lunch,
);

final _recipe = Recipe(
  id: 'r',
  name: 'Porridge',
  ingredients: const [
    RecipeIngredient(
      id: 'i',
      name: 'Oats',
      calories: 300,
      protein: 1,
      carbs: 1,
      fat: 1,
    ),
  ],
  createdAt: _today,
);

void main() {
  late DateTime now;
  late _Storage storage;
  late TestApp app;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    now = DateTime(2026, 6, 10, 8, 30);
    storage = _Storage();
    app = await TestApp.create(clock: () => now, storage: storage);
  });

  List<Meal> mealsOf(DateTime day) => app.nutrition.dailyLogOf(day).meals;
  Meal logged() => mealsOf(_today).single;

  Future<void> tapText(WidgetTester t, String text) async {
    await t.ensureVisible(find.text(text).last);
    await t.pumpAndSettle();
    await t.tap(find.text(text).last);
    await t.pumpAndSettle();
  }

  Future<void> back(WidgetTester t) async {
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
  }

  // ── Choosing a food ───────────────────────────

  testWidgets('searching ignores case and accents', (t) async {
    await app.library.addSavedFood(_food('Süt'));
    await app.library.addSavedFood(_food('Ekmek'));
    await app.open(t, const AddEditMealScreen());
    await tapText(t, en.pickFromFoods);
    expect(find.text(en.recentFoods), findsNothing);
    expect(find.text(en.frequentFoods), findsNothing);
    expect(find.text(en.categoryGeneral), findsOneWidget);
    await t.enterText(find.byType(TextField).last, 'SUT');
    await t.pumpAndSettle();
    expect(find.text('Ekmek'), findsNothing);
    await t.enterText(find.byType(TextField).last, 'zzz');
    await t.pumpAndSettle();
    expect(find.text(en.noFoodsFound), findsOneWidget);
    await t.enterText(find.byType(TextField).last, 'sut');
    await t.pumpAndSettle();
    await tapText(t, 'Süt');
    expect(fieldText(t, en.mealName), 'Süt');
  });

  testWidgets('a food eaten in a group comes back with its amount', (t) async {
    await app.nutrition.addMeal(_group, day: _yesterday);
    await app.open(t, const AddEditMealScreen());
    await tapText(t, en.pickFromFoods);
    expect(find.text(en.recentFoods), findsOneWidget);
    expect(find.text('Plate'), findsNothing);
    expect(find.text('200 g · 260 kcal'), findsOneWidget);
    await tapText(t, 'Rice');
    expect(fieldText(t, en.amountG), '200');
    expect(fieldText(t, en.caloriesKcal), '130');
    await tapText(t, en.add);
    expect(logged().calories, 260);
    expect(app.library.savedFoods, isEmpty);
  });

  testWidgets('a meal from a cooked dish offers nothing to pick', (t) async {
    await app.nutrition.addMeal(
      Meal.fromItems(
        id: 'c',
        name: 'Stew',
        items: _group.items,
        timestamp: _yesterday,
        mealType: MealType.dinner,
        cooked: (dishId: 'd', part: 0.25),
      ),
      day: _yesterday,
    );
    await app.open(t, const AddEditMealScreen());
    expect(find.text(en.pickFromFoods), findsNothing);
  });

  testWidgets('days before the last 30 do not count', (t) async {
    await app.nutrition.addMeal(_meal('Old'), day: DateTime(2026, 5, 11));
    await app.open(t, const AddEditMealScreen());
    expect(find.text(en.pickFromFoods), findsNothing);
    await app.nutrition.addMeal(_meal('New'), day: DateTime(2026, 5, 12));
    await t.pumpAndSettle();
    await tapText(t, en.pickFromFoods);
    expect(find.text('New'), findsOneWidget);
    expect(find.text('Old'), findsNothing);
  });

  testWidgets('a group opens the amount form with the last 150 g', (t) async {
    await app.library.addSavedFood(_food('Oats', servingGrams: 50));
    await app.nutrition.addMeal(_meal('Oats'), day: _yesterday);
    await app.open(t, const AddMealGroupScreen(initialName: 'Lunch'));
    await tapText(t, en.pickFromFoods);
    await tapText(t, 'Oats');
    expect(fieldText(t, en.amountG), '150');
    await tapText(t, en.save);
    await tapText(t, en.add);
    expect(logged().items.single.quantity, 3);
    expect(logged().calories, 750); // values of the library
  });

  testWidgets('a meal being edited gets the totals of the last amount', (
    t,
  ) async {
    await app.nutrition.addMeal(_meal('Oats'), day: _yesterday);
    final edited = _meal('Soup', id: 'e');
    await app.nutrition.addMeal(edited, day: _today);
    await app.open(t, AddEditMealScreen(meal: edited));
    await tapText(t, en.pickFromFoods);
    await tapText(t, 'Oats');
    expect(fieldText(t, en.amountG), '150');
    expect(fieldText(t, en.caloriesKcal), '375');
    await t.enterText(field(en.amountG), '300');
    await t.pump();
    await tapText(t, en.save);
    expect(logged().calories, 750);
    expect(logged().extraNutrients, {'Fiber': 6});
  });

  testWidgets('a recipe takes one serving', (t) async {
    await app.nutrition.addMeal(_meal('Oats'), day: _yesterday);
    await app.open(t, const RecipeEditScreen());
    await t.enterText(find.byType(TextField).first, 'Porridge');
    await tapText(t, en.pickFromFoods);
    expect(find.text('100 g · 250 kcal'), findsOneWidget);
    await tapText(t, 'Oats');
    expect(fieldText(t, en.amountG), '100');
    await tapText(t, en.save);
    await tapText(t, en.add);
    final ingredient = app.library.recipes.single.ingredients.single;
    expect(ingredient.quantity, 1);
    expect(ingredient.calories, 250);
    expect(ingredient.foodId, null);
  });

  // ── Type by time ──────────────────────────────

  MealType selected(WidgetTester t) => MealType.values.firstWhere(
    (type) => t
        .widget<FilterChip>(find.widgetWithText(FilterChip, type.l10nName(en)))
        .selected,
  );

  Future<void> setTime(WidgetTester t, int hour) async {
    await tapText(t, en.mealTime);
    Navigator.of(
      t.element(find.byType(TimePickerDialog)),
    ).pop(TimeOfDay(hour: hour, minute: 0));
    await t.pumpAndSettle();
  }

  for (final (name, screen) in [
    ('single meal', () => const AddEditMealScreen()),
    ('group', () => const AddMealGroupScreen()),
    ('recipe', () => Scaffold(body: UseRecipeSheet(recipe: _recipe))),
  ]) {
    testWidgets('$name: the type follows the time until chosen', (t) async {
      now = DateTime(2026, 6, 10, 17);
      await app.open(t, screen());
      expect(selected(t), MealType.dinner);
      // The automatic choice alone is nothing to keep.
      await back(t);
      expect(app.drafts.unfinishedMeals(app.nutrition), isEmpty);

      await app.open(t, screen());
      await setTime(t, 12);
      expect(selected(t), MealType.lunch);
      await tapText(t, MealType.extra.l10nName(en));
      await setTime(t, 8);
      expect(selected(t), MealType.extra);
      await back(t);

      // From the draft, at another time of the day.
      now = DateTime(2026, 6, 10, 23);
      await app.open(t, screen());
      expect(selected(t), MealType.extra);
      await setTime(t, 9);
      expect(selected(t), MealType.extra);

      // An emptied form starts over.
      await tapText(t, en.clearDraft);
      expect(selected(t), MealType.snack);
      await setTime(t, 9);
      expect(selected(t), MealType.breakfast);
      await tapText(t, en.undo);
      expect(selected(t), MealType.extra);
      await setTime(t, 13);
      expect(selected(t), MealType.extra);
    });
  }

  testWidgets('a stored meal keeps its type when the time changes', (t) async {
    await app.nutrition.addMeal(_group, day: _today);
    await app.open(t, AddMealGroupScreen(meal: _group));
    await setTime(t, 8);
    expect(selected(t), MealType.lunch);
  });

  // ── Copying ───────────────────────────────────

  /// The dashboard animates forever, so pumpAndSettle would never return.
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> tap(WidgetTester t, Finder finder) async {
    await t.tap(finder);
    await settle(t);
  }

  Future<void> openDashboard(WidgetTester t) async {
    await app.pump(t, const SizedBox());
    Navigator.of(
      t.element(find.byType(SizedBox).first),
    ).push(MaterialPageRoute<void>(builder: (_) => const DashboardScreen()));
    await settle(t);
  }

  Future<void> copyTo(WidgetTester t, DateTime? day) async {
    await tap(t, find.byType(PopupMenuButton<String>));
    await tap(t, find.text(en.copy));
    final picker = t.widget<DatePickerDialog>(find.byType(DatePickerDialog));
    expect(picker.initialDate, _today);
    Navigator.of(t.element(find.byType(DatePickerDialog))).pop(day);
    await settle(t);
  }

  /// Everything but the ids and the moment of creation.
  Map<String, dynamic> contents(Meal meal) => meal.toJson()
    ..remove('id')
    ..remove('timestamp')
    ..['items'] = [for (final item in meal.items) item.toJson()..remove('id')];

  testWidgets('a copy has the same contents and lives on its own', (t) async {
    await app.nutrition.addMeal(_group, day: _yesterday);
    app.nutrition.selectDate(_yesterday);
    await openDashboard(t);
    await copyTo(t, null); // cancelled
    expect(mealsOf(_today), isEmpty);
    await copyTo(t, _today);

    final copy = logged();
    expect(contents(copy), contents(_group));
    final ids = {
      for (final m in [copy, _group]) ...[
        m.id,
        for (final item in m.items) item.id,
      ],
    };
    expect(ids, hasLength(6));
    expect(app.library.savedFoods, isEmpty);
    expect(app.nutrition.selectedDate, _yesterday);

    await app.nutrition.updateMeal(copy.copyWith(name: 'Other'), day: _today);
    expect(mealsOf(_yesterday).single.toJson(), _group.toJson());
    await app.nutrition.deleteMeal('g', day: _yesterday);
    expect(logged().name, 'Other');
  });

  testWidgets('undo removes the copy and nothing else', (t) async {
    await app.nutrition.addMeal(_meal('Soup'), day: _today);
    await openDashboard(t);
    await copyTo(t, _today);
    expect(mealsOf(_today), hasLength(2));
    expect(contents(mealsOf(_today).last), contents(_meal('Soup')));
    await tap(t, find.text(en.undo));
    expect(logged().id, 'm');
  });

  testWidgets('the offer to undo goes away', (t) async {
    await app.nutrition.addMeal(_meal('Soup'), day: _today);
    await openDashboard(t);
    await copyTo(t, _today);
    expect(find.text(en.undo), findsOneWidget);
    await t.pump(const Duration(seconds: 7));
    await settle(t);
    expect(find.text(en.undo), findsNothing);
  });

  testWidgets('a copy that cannot be written changes nothing', (t) async {
    await app.nutrition.addMeal(_meal('Soup'), day: _today);
    await openDashboard(t);
    storage.failing = true;
    await copyTo(t, _today);
    expect(find.text(en.changeNotSaved), findsOneWidget);
    expect(logged().id, 'm');
  });

  testWidgets('from the meals of the day before the selected one', (t) async {
    await app.nutrition.addMeal(_meal('Soup'), day: _yesterday);
    await openDashboard(t);
    await tap(t, find.byType(FloatingActionButton));
    await tap(t, find.text(en.fromPreviousDay));
    await tap(t, find.text('Soup'));
    expect(contents(logged()), contents(_meal('Soup')));
    expect(mealsOf(_yesterday).single.id, 'm');
    await tap(t, find.text(en.undo));
    expect(mealsOf(_today), isEmpty);

    app.nutrition.selectDate(_yesterday); // the day before that is empty
    await settle(t);
    await tap(t, find.byType(FloatingActionButton));
    expect(find.text(en.quickAddFood), findsOneWidget);
    expect(find.text(en.fromPreviousDay), findsNothing);
  });

  test('copies made at once are separate meals', () async {
    await Future.wait([
      for (var i = 0; i < 5; i++)
        app.nutrition.copyMeal(_meal('Soup'), day: _today),
    ]);
    expect({for (final m in mealsOf(_today)) m.id}, hasLength(5));
  });

  testWidgets('the picker fits a small phone with a large font', (t) async {
    await app.nutrition.addMeal(_group, day: _yesterday);
    await app.open(t, const AddEditMealScreen());
    await tapText(t, en.pickFromFoods);
    t.view.physicalSize = const Size(320, 568);
    t.view.viewInsets = const FakeViewPadding(bottom: 260);
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
