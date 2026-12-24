import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/recipe.dart';
import 'package:kalori_takip/models/saved_food.dart';
import 'package:kalori_takip/providers/restore_backup.dart';
import 'package:kalori_takip/screens/add_edit_meal_screen.dart';
import 'package:kalori_takip/screens/add_meal_group_screen.dart';
import 'package:kalori_takip/screens/dashboard_screen.dart';
import 'package:kalori_takip/screens/recipe_edit_screen.dart';
import 'package:kalori_takip/screens/saved_food_edit_screen.dart';
import 'package:kalori_takip/screens/use_recipe_sheet.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:kalori_takip/widgets/barcode_scan_page.dart';
import 'package:kalori_takip/widgets/quantity_field.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

final _now = DateTime(2026, 6, 1, 12);

SavedFood _food(double? servingGrams, {String name = 'Oats'}) => SavedFood(
  id: 'f_$name',
  name: name,
  calories: 250,
  protein: 10,
  carbs: 40,
  fat: 5,
  extraNutrients: const {'Fiber': 8},
  servingGrams: servingGrams,
  createdAt: _now,
);

/// 150 g of something with 250 kcal per 100 g.
final _meal = Meal(
  id: 'm',
  name: 'Oats',
  calories: 375,
  protein: 15,
  carbs: 60,
  fat: 7.5,
  quantity: 1.5,
  servingGrams: 100,
  extraNutrients: const {'Fiber': 12, 'Iron': 3},
  timestamp: _now,
  mealType: MealType.lunch,
);

Recipe _recipe({double? servingGrams = 100, double calories = 250}) => Recipe(
  id: 'r',
  name: 'Porridge',
  ingredients: [
    RecipeIngredient(
      id: 'i',
      name: 'Oats',
      calories: calories,
      protein: 10,
      carbs: 40,
      fat: 5,
      quantity: 1.5,
      servingGrams: servingGrams,
    ),
  ],
  createdAt: _now,
);

void main() {
  late TestApp app;
  late Directory documents;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    documents = Directory.systemTemp.createTempSync('besin_grams');
    app = await TestApp.create(
      clock: () => _now,
      storage: StorageService(documentsDirectory: () async => documents),
    );
    // The scanner page needs a camera plugin; deny it so it stays idle.
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel(
      'dev.steenbakker.mobile_scanner/scanner/method',
    );
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => switch (call.method) {
        'state' => 2,
        'request' => false,
        _ => null,
      },
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  });
  tearDown(() => documents.deleteSync(recursive: true));

  Meal logged() => app.nutrition.currentDailyLog.meals.single;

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

  Future<void> type(WidgetTester t, String label, String text) async {
    await t.enterText(field(label), text);
    await t.pump();
  }

  Future<void> pick(WidgetTester t, [String name = 'Oats']) async {
    await tapText(t, en.pickFromFoods);
    await tapText(t, en.categoryGeneral);
    await tapText(t, name);
  }

  Future<void> scan(WidgetTester t, Map<String, dynamic> product) =>
      http.runWithClient(
        () async {
          await t.tap(find.text(en.barcodeScan));
          await t.pumpAndSettle();
          Navigator.of(t.element(find.byType(BarcodeScanPage))).pop('111');
          await t.pumpAndSettle();
        },
        () => MockClient(
          (_) async => http.Response(
            jsonEncode({
              'status': 1,
              'product': {'product_name': 'Muesli', ...product},
            }),
            200,
          ),
        ),
      );

  String after(WidgetTester t) => t
      .widgetList<Text>(
        find.descendant(
          of: find.byKey(const ValueKey('remaining_after')).last,
          matching: find.byType(Text),
        ),
      )
      .elementAt(1)
      .data!;

  // ── Entering grams ────────────────────────────

  testWidgets('150 g of a food with 250 kcal per 100 g is 375 kcal', (t) async {
    await app.library.addSavedFood(_food(100));
    await app.open(t, const AddEditMealScreen());
    await pick(t);
    expect(fieldText(t, en.amountG), '100');
    await type(t, en.amountG, '150');
    expect(after(t), '1625 kcal');
    await tapText(t, en.add);
    expect(logged().calories, 375);
    expect(logged().quantity, 1.5);
    expect(logged().servingGrams, 100);
    expect(logged().extraNutrients, {'Fiber': 12});
  });

  testWidgets('45 g of a food with 30 g servings is 1.5 servings', (t) async {
    await app.library.addSavedFood(_food(30));
    await app.open(t, const AddEditMealScreen());
    await pick(t);
    expect(fieldText(t, en.quantityLabel), '1');
    await tapText(t, 'g');
    expect(fieldText(t, en.amountG), '30');
    await type(t, en.amountG, '45');
    await tapText(t, en.unitServing);
    expect(fieldText(t, en.quantityLabel), '1.5');
    await tapText(t, en.add);
    expect(logged().quantity, 1.5);
    expect(logged().calories, 375);
  });

  testWidgets('grams need the weight of a serving', (t) async {
    await app.open(t, const AddEditMealScreen());
    await tapText(t, 'g');
    expect(field(en.amountG), findsNothing);
    await type(t, en.valuesForGramsLabel, '30');
    await tapText(t, 'g');
    expect(fieldText(t, en.amountG), '30');
    await type(t, en.valuesForGramsLabel, '0');
    await type(t, en.mealName, 'X');
    await type(t, en.caloriesKcal, '1');
    for (final label in [en.proteinG, en.carbsG, en.fatG]) {
      await type(t, label, '1');
    }
    await tapText(t, en.add);
    expect(find.text(en.invalidValue), findsOneWidget);
    expect(app.nutrition.currentDailyLog.meals, isEmpty);
  });

  testWidgets('a group: grams, remaining card, list and total', (t) async {
    await app.library.addSavedFood(_food(100));
    await app.open(t, const AddMealGroupScreen(initialName: 'Lunch'));
    await pick(t);
    await type(t, en.amountG, '150');
    expect(after(t), '1625 kcal');
    await type(t, en.amountG, ''); // one serving, as when saving
    expect(after(t), '1750 kcal');
    await type(t, en.amountG, '150');
    await tapText(t, en.save);
    expect(find.textContaining('(150 g)'), findsOneWidget);
    expect(after(t), '1625 kcal');
    await tapText(t, en.add);
    expect(logged().calories, 375);
    expect(logged().items.single.servingGrams, 100);
    expect(logged().items.single.quantity, 1.5);
  });

  testWidgets('from a saved food through a recipe to the meal', (t) async {
    await app.open(t, const SavedFoodEditScreen());
    await type(t, en.mealName, 'Oats');
    await type(t, en.caloriesKcal, '120');
    await type(t, en.valuesForGramsLabel, '30');
    await tapText(t, en.add);
    expect(app.library.savedFoods.single.servingGrams, 30);

    await app.open(t, const RecipeEditScreen());
    await t.enterText(find.byType(TextField).first, 'Porridge');
    await pick(t);
    await tapText(t, en.save);
    expect(find.textContaining('(30 g)'), findsOneWidget);
    await tapText(t, 'Oats');
    await type(t, en.amountG, '45');
    await tapText(t, en.save);
    expect(find.textContaining('(45 g)'), findsOneWidget);
    await tapText(t, en.add);

    final recipe = app.library.recipes.single;
    expect(recipe.ingredients.single.quantity, 1.5);
    await app.open(t, Scaffold(body: UseRecipeSheet(recipe: recipe)));
    expect(find.text('45'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, en.amountG), '60');
    await t.pumpAndSettle();
    expect(after(t), '1760 kcal');
    await tapText(t, en.logRecipe);
    expect(logged().items.single.servingGrams, 30);
    expect(logged().items.single.quantity, 2);
    expect(logged().calories, 240);
  });

  testWidgets('the meal list shows grams', (t) async {
    await app.nutrition.addMeal(_meal);
    await app.pump(t, const SizedBox());
    Navigator.of(
      t.element(find.byType(SizedBox).first),
    ).push(MaterialPageRoute<void>(builder: (_) => const DashboardScreen()));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 400));
    }
    expect(find.textContaining('150 g  '), findsOneWidget);
    expect(find.textContaining('×'), findsNothing);
  });

  test('re-saving a food without a weight drops the old one', () async {
    await app.library.addSavedFood(_food(100));
    await app.library.addSavedFood(_food(null));
    expect(app.library.savedFoods.single.servingGrams, null);
  });

  // ── What the values are for ───────────────────

  testWidgets('forms per serving ask what the values are for', (t) async {
    await app.nutrition.addMeal(_meal);
    for (final (screen, open) in [
      (const AddEditMealScreen(), null),
      (const AddMealGroupScreen(), en.addItem),
      (const RecipeEditScreen(), en.addIngredient),
      (const SavedFoodEditScreen(), null),
    ]) {
      await app.open(t, screen);
      if (open != null) await tapText(t, open);
      expect(field(en.valuesForGramsLabel), findsOneWidget, reason: '$screen');
      expect(field(en.servingGramsLabel), findsNothing, reason: '$screen');
      // Nothing was known before, so there is nothing to warn about.
      await type(t, en.valuesForGramsLabel, '30');
      await type(t, en.valuesForGramsLabel, '50');
      expect(find.text(en.valuesKeptForGrams('50')), findsNothing);
      await t.pumpWidget(const SizedBox());
    }
    await app.open(t, AddEditMealScreen(meal: _meal));
    expect(field(en.valuesForGramsLabel), findsNothing);
    await type(t, en.servingGramsLabel, '50');
    expect(find.text(en.valuesKeptForGrams('50')), findsNothing);
  });

  Future<void> expectWarning(WidgetTester t) async {
    final warning = find.text(en.valuesKeptForGrams('30'));
    expect(warning, findsNothing);
    await type(t, en.valuesForGramsLabel, '30');
    expect(warning, findsOneWidget);
    expect(fieldText(t, en.caloriesKcal), '250');
    expect(fieldText(t, en.proteinG), '10');
    await type(t, en.valuesForGramsLabel, '');
    expect(warning, findsNothing);
    await type(t, en.valuesForGramsLabel, '100');
    expect(find.text(en.valuesKeptForGrams('100')), findsNothing);
    await type(t, en.valuesForGramsLabel, '30');
    expect(warning, findsOneWidget);
    // The user is adapting the values: "did not change" is no longer true.
    await type(t, en.caloriesKcal, '75');
    expect(warning, findsNothing);
    await type(t, en.caloriesKcal, '250');
    expect(warning, findsOneWidget);
  }

  testWidgets('a new meal warns that the values did not change', (t) async {
    await app.library.addSavedFood(_food(100));
    await app.open(t, const AddEditMealScreen());
    await pick(t);
    await expectWarning(t);
    await back(t);
    await app.open(t, const AddEditMealScreen()); // from the draft
    expect(find.text(en.valuesKeptForGrams('30')), findsOneWidget);
  });

  testWidgets('a food in a group warns', (t) async {
    await app.library.addSavedFood(_food(100));
    await app.open(t, const AddMealGroupScreen());
    await pick(t);
    await expectWarning(t);
  });

  testWidgets('a recipe ingredient warns', (t) async {
    await app.open(t, RecipeEditScreen(recipe: _recipe()));
    await tapText(t, 'Oats');
    await expectWarning(t);
  });

  testWidgets('a saved food warns', (t) async {
    await app.library.addSavedFood(_food(100));
    await app.open(
      t,
      SavedFoodEditScreen(food: app.library.savedFoods.single),
    );
    await expectWarning(t);
  });

  // ── Barcode ───────────────────────────────────

  testWidgets('values per 100 g come with grams selected', (t) async {
    await app.open(t, const AddEditMealScreen());
    await scan(t, {
      'nutriments': {'energy-kcal_100g': 250},
    });
    expect(fieldText(t, en.valuesForGramsLabel), '100');
    await type(t, en.amountG, '150');
    await tapText(t, en.add);
    expect(logged().calories, 375);
  });

  for (final (quantity, unit, expected) in [
    (30, 'g', '30'),
    ('250', 'ml', '250'),
    (1, 'oz', ''),
    (30, null, ''),
    (0, 'g', ''),
  ]) {
    testWidgets('a serving of $quantity $unit', (t) async {
      await app.open(t, const AddMealGroupScreen());
      await tapText(t, en.addItem);
      await scan(t, {
        'nutriments': {'energy-kcal_serving': 120},
        'serving_quantity': quantity,
        'serving_quantity_unit': ?unit,
      });
      expect(fieldText(t, en.valuesForGramsLabel), expected);
      expect(fieldText(t, en.quantityLabel), '1');
    });
  }

  // ── Changing the amount of a logged meal ──────

  testWidgets('150 → 15 → 150 g scales everything and comes back', (t) async {
    await app.nutrition.addCustomNutrient('Fiber'); // 'Iron' has no field
    await app.nutrition.setTrackFat(false);
    await app.nutrition.addMeal(_meal);
    await app.open(t, AddEditMealScreen(meal: _meal));
    expect(find.text(en.nutritionValuesTotal), findsOneWidget);
    expect(after(t), '1625 kcal');

    await type(t, en.amountG, '15');
    expect(fieldText(t, en.caloriesKcal), '37.5');
    expect(after(t), '1963 kcal');
    await type(t, en.amountG, '');
    expect(fieldText(t, en.caloriesKcal), '37.5');
    await type(t, en.amountG, '150');
    expect(fieldText(t, en.caloriesKcal), '375');
    await tapText(t, en.save);
    expect(logged().toJson(), _meal.toJson());

    await app.open(t, AddEditMealScreen(meal: _meal));
    await type(t, en.amountG, '300');
    await tapText(t, en.save);
    expect(logged().quantity, 3);
    expect(logged().calories, 750);
    expect(logged().fat, 15); // hidden
    expect(logged().extraNutrients, {'Fiber': 24, 'Iron': 6});
  });

  testWidgets('a corrected value is scaled from the correction', (t) async {
    await app.nutrition.addMeal(_meal);
    await app.open(t, AddEditMealScreen(meal: _meal));
    await type(t, en.caloriesKcal, '300');
    await type(t, en.amountG, '300');
    await tapText(t, en.save);
    expect(logged().calories, 600);
    expect(logged().protein, 30);
  });

  testWidgets('unit and serving weight leave the totals alone', (t) async {
    await app.nutrition.addMeal(_meal);
    await app.open(t, AddEditMealScreen(meal: _meal));
    await tapText(t, en.unitServing);
    await type(t, en.servingGramsLabel, '50');
    await tapText(t, en.save);
    expect(logged().calories, 375);
    expect(logged().quantity, 1.5);
    expect(logged().servingGrams, 50);
  });

  testWidgets('another food picked while editing starts at its own amount', (
    t,
  ) async {
    await app.library.addSavedFood(_food(100, name: 'Rice'));
    await app.nutrition.addMeal(_meal);
    await app.open(t, AddEditMealScreen(meal: _meal));
    await pick(t, 'Rice');
    expect(fieldText(t, en.amountG), '100');
    expect(fieldText(t, en.caloriesKcal), '250');
    await type(t, en.amountG, '200');
    await tapText(t, en.save);
    expect(logged().calories, 500);
    expect(logged().extraNutrients, {'Fiber': 16});
  });

  testWidgets('an old meal without a weight can be scaled by servings', (
    t,
  ) async {
    final json = _meal.toJson()..remove('servingGrams');
    final old = Meal.fromJson(json);
    await app.nutrition.addMeal(old);
    await app.open(t, AddEditMealScreen(meal: old));
    expect(fieldText(t, en.quantityLabel), '1.5');
    await tapText(t, en.save);
    expect(logged().toJson(), json);
    await app.open(t, AddEditMealScreen(meal: old));
    await type(t, en.quantityLabel, '3');
    await tapText(t, en.save);
    expect(logged().calories, 750);
  });

  // ── Drafts ────────────────────────────────────

  testWidgets('a draft keeps the unit and the typed grams', (t) async {
    await app.library.addSavedFood(_food(30));
    await app.open(t, const AddEditMealScreen());
    await pick(t);
    await tapText(t, 'g');
    await type(t, en.amountG, '100');
    await back(t);
    await app.open(t, const AddEditMealScreen());
    expect(fieldText(t, en.amountG), '100');
    await tapText(t, en.add);
    expect(logged().quantity, 100 / 30);
  });

  testWidgets('the draft of an edit goes on scaling', (t) async {
    await app.nutrition.addMeal(_meal);
    await app.open(t, AddEditMealScreen(meal: _meal));
    await type(t, en.amountG, '300');
    await type(t, en.amountG, ''); // the values still belong to 300 g
    await back(t);
    await app.open(t, AddEditMealScreen(meal: _meal));
    expect(fieldText(t, en.caloriesKcal), '750');
    await type(t, en.amountG, '100');
    expect(fieldText(t, en.caloriesKcal), '250');
    await tapText(t, en.clearDraft);
    expect(fieldText(t, en.amountG), '150');
    expect(fieldText(t, en.caloriesKcal), '375');
    await type(t, en.amountG, '300');
    expect(fieldText(t, en.caloriesKcal), '750');
  });

  /// Rewrites the stored drafts as the previous version wrote them.
  Future<void> ageDrafts() async {
    Object? strip(Object? value) => switch (value) {
      final Map<String, dynamic> map => {
        for (final e in map.entries)
          if (!const {
            'grams',
            'serving',
            'servingGrams',
            'totalsFor',
          }.contains(e.key))
            e.key: strip(e.value),
      },
      final List<dynamic> list => [for (final v in list) strip(v)],
      _ => value,
    };
    final prefs = await SharedPreferences.getInstance();
    final drafts = strip(jsonDecode(prefs.getString('form_drafts')!));
    await prefs.setString('form_drafts', jsonEncode(drafts));
    app = await TestApp.create(clock: () => _now);
  }

  testWidgets('drafts from before grams still open', (t) async {
    final old = Meal.fromJson(_meal.toJson()..remove('servingGrams'));
    await app.nutrition.addMeal(old);
    await app.open(t, const AddEditMealScreen());
    await type(t, en.mealName, 'New');
    await type(t, en.quantityLabel, '2,5');
    await back(t);
    await app.open(t, AddEditMealScreen(meal: old));
    await type(t, en.caloriesKcal, '300');
    await back(t);
    await app.open(t, const SavedFoodEditScreen());
    await type(t, en.mealName, 'Rice');
    await back(t);
    await app.open(t, const AddMealGroupScreen());
    await tapText(t, en.addItem);
    await type(t, en.mealName, 'Half');
    await back(t);
    await back(t);
    await ageDrafts();

    await app.open(t, const AddEditMealScreen());
    expect(fieldText(t, en.mealName), 'New');
    expect(fieldText(t, en.quantityLabel), '2,5');
    await back(t);
    await app.open(t, AddEditMealScreen(meal: old));
    expect(fieldText(t, en.caloriesKcal), '300');
    await type(t, en.quantityLabel, '3');
    expect(fieldText(t, en.caloriesKcal), '600');
    await back(t);
    await app.open(t, const SavedFoodEditScreen());
    expect(fieldText(t, en.mealName), 'Rice');
    await back(t);
    await app.open(t, const AddMealGroupScreen());
    await tapText(t, en.unfinishedFood);
    expect(fieldText(t, en.mealName), 'Half');
  });

  testWidgets('a recipe draft keeps its grams when the recipe changes', (
    t,
  ) async {
    Future<void> use(Recipe recipe) =>
        app.open(t, Scaffold(body: UseRecipeSheet(recipe: recipe)));
    await use(_recipe());
    await t.enterText(find.widgetWithText(TextField, en.amountG), '200');
    await t.pumpAndSettle();
    await back(t);
    await use(_recipe(servingGrams: 50, calories: 125));
    expect(find.text('200'), findsOneWidget);
    expect(after(t), '1500 kcal');
    await back(t);
    // Without a weight, "200" must not turn into 200 servings: it was 2.
    await use(_recipe(servingGrams: null));
    expect(find.byType(UnitSelector), findsNothing);
    expect(find.text('2'), findsOneWidget);
  });

  // ── Backup ────────────────────────────────────

  test('a backup keeps grams, and one without them still loads', () async {
    await app.library.addSavedFood(_food(30));
    await app.library.addRecipe(_recipe());
    await app.nutrition.addMeal(_meal);
    final backup = jsonEncode(app.storage.buildBackupMap());
    Future<void> restore(String json) => restoreBackup(
      json,
      nutrition: app.nutrition,
      library: app.library,
      workout: app.workout,
    );

    await app.nutrition.deleteMeal('m');
    await app.library.deleteRecipe('r');
    await app.library.deleteSavedFood('f_Oats');
    await restore(backup);
    expect(logged().toJson(), _meal.toJson());
    expect(app.library.savedFoods.single.servingGrams, 30);
    expect(app.library.recipes.single.ingredients.single.servingGrams, 100);

    // Sections are JSON, whether nested or encoded as text.
    final old = backup.replaceAll(RegExp(r',\\*"servingGrams\\*":[0-9.]+'), '');
    expect(old, isNot(contains('servingGrams')));
    await restore(old);
    expect(logged().servingGrams, null);
    expect(logged().calories, 375);
    expect(app.library.savedFoods.single.servingGrams, null);
  });

  // ── Layout ────────────────────────────────────

  testWidgets('forms with grams fit a small phone with a large font', (
    t,
  ) async {
    await app.nutrition.addMeal(_meal);
    for (final (screen, open) in [
      (AddEditMealScreen(meal: _meal), null),
      (const AddMealGroupScreen(), en.addItem),
      (const RecipeEditScreen(), en.addIngredient),
      (const SavedFoodEditScreen(), null),
      (Scaffold(body: UseRecipeSheet(recipe: _recipe())), null),
    ]) {
      await app.open(t, screen);
      if (open != null) await tapText(t, open);
      t.view.physicalSize = const Size(320, 568);
      t.view.viewInsets = const FakeViewPadding(bottom: 260);
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: '$screen');
      t.platformDispatcher.clearTextScaleFactorTestValue();
      t.view.viewInsets = FakeViewPadding.zero;
      await t.pumpWidget(const SizedBox());
    }
  });
}
