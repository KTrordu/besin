import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kalori_takip/models/form_draft.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/recipe.dart';
import 'package:kalori_takip/models/saved_food.dart';
import 'package:kalori_takip/providers/restore_backup.dart';
import 'package:kalori_takip/screens/add_edit_meal_screen.dart';
import 'package:kalori_takip/screens/add_meal_group_screen.dart';
import 'package:kalori_takip/screens/recipe_edit_screen.dart';
import 'package:kalori_takip/screens/use_recipe_sheet.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:kalori_takip/widgets/barcode_scan_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/phone_prefs.dart';
import '../helpers/test_app.dart';

final _now = DateTime(2026, 6, 1, 12);

final _oats = SavedFood(
  id: 'f1',
  name: 'Oats',
  calories: 400,
  protein: 12,
  carbs: 60,
  fat: 8,
  barcode: '869000',
  extraNutrients: const {'Fiber': 10},
  servingGrams: 100,
  createdAt: _now,
);

/// 1200 kcal: 200 g of rice (800) and 2 servings of beans (400).
Recipe _recipe({double? servings, double rice = 2}) => Recipe(
  id: 'r',
  name: 'Pilaf',
  servings: servings,
  ingredients: [
    RecipeIngredient(
      id: 'i1',
      name: 'Rice',
      calories: 400,
      protein: 8,
      carbs: 80,
      fat: 1,
      quantity: rice,
      servingGrams: 100,
    ),
    const RecipeIngredient(
      id: 'i2',
      name: 'Beans',
      calories: 200,
      protein: 10,
      carbs: 30,
      fat: 1,
      quantity: 2,
      extraNutrients: {'Fiber': 4},
    ),
  ],
  createdAt: _now,
);

void main() {
  late TestApp app;
  late Directory documents;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    documents = Directory.systemTemp.createTempSync('besin_recipe');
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
  RecipeIngredient saved() => app.library.recipes.single.ingredients.single;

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

  Future<void> restart(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    SharedPreferences.resetStatic();
    app = await TestApp.create(
      clock: () => _now,
      storage: StorageService(documentsDirectory: () async => documents),
    );
  }

  Future<void> scan(WidgetTester t, String code, http.Response reply) =>
      http.runWithClient(() async {
        await t.tap(find.text(en.barcodeScan));
        await t.pumpAndSettle();
        Navigator.of(t.element(find.byType(BarcodeScanPage))).pop(code);
        await t.pumpAndSettle();
      }, () => MockClient((_) async => reply));

  http.Response muesli() => http.Response(
    jsonEncode({
      'status': 1,
      'product': {
        'product_name': 'Muesli',
        'nutriments': {'energy-kcal_100g': 370},
      },
    }),
    200,
  );

  Future<void> pickOats(WidgetTester t) async {
    await tapText(t, en.pickFromFoods);
    await tapText(t, en.categoryGeneral);
    await tapText(t, 'Oats');
  }

  Future<void> openNew(WidgetTester t) async {
    await app.open(t, const RecipeEditScreen());
    await t.enterText(find.byType(TextField).first, 'Granola');
    await t.pump();
  }

  // ── Creating a recipe ─────────────────────────

  testWidgets('scanning a saved food fills in the ingredient', (t) async {
    await app.library.addSavedFood(_oats);
    await openNew(t);
    await tapText(t, en.addIngredient);
    await scan(t, '869000', http.Response('', 500));
    expect(find.text(en.scanRefFromFavorites('1')), findsOneWidget);
    await t.enterText(field(en.amountG), '50');
    await tapText(t, en.save);
    await tapText(t, en.add);
    expect(saved().foodId, 'f1');
    expect(saved().quantity, 0.5);
    expect(saved().extraNutrients, {'Fiber': 10});
  });

  testWidgets('scanning another food drops what belonged to the old one', (
    t,
  ) async {
    await app.library.addSavedFood(_oats);
    await openNew(t);
    await pickOats(t);
    await scan(t, '111', muesli());
    expect(find.text(en.scanRefFromApi), findsOneWidget);
    expect(fieldText(t, en.amountG), '100');
    await tapText(t, en.save);
    await tapText(t, en.add);
    expect(saved().name, 'Muesli');
    expect(saved().calories, 370);
    expect(saved().foodId, null);
    expect(saved().extraNutrients, isEmpty);
    expect(saved().servingGrams, 100);
  });

  for (final (status, message) in [
    (404, en.productNotFound),
    (503, en.barcodeServiceError),
  ]) {
    testWidgets('HTTP $status is shown in the form and changes nothing', (
      t,
    ) async {
      await app.library.addSavedFood(_oats);
      await openNew(t);
      await pickOats(t);
      await scan(t, '111', http.Response('{}', status));
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(message),
        ),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsNothing);
      await tapText(t, en.save);
      await tapText(t, en.add);
      expect(saved().foodId, 'f1');
      expect(saved().extraNutrients, {'Fiber': 10});
    });
  }

  testWidgets('a chosen food asks for its amount first', (t) async {
    await app.library.addSavedFood(_oats);
    await openNew(t);
    await pickOats(t);
    expect(fieldText(t, en.mealName), 'Oats');
    expect(fieldText(t, en.amountG), '100');
    await tapText(t, en.unitServing);
    await t.enterText(field(en.quantityLabel), '1,5');
    await tapText(t, en.save);
    expect(find.textContaining('(150 g)'), findsOneWidget);
    await tapText(t, en.add);
    expect(saved().quantity, 1.5);
    expect(saved().foodId, 'f1');
  });

  testWidgets('a chosen food is not added when its form is closed', (t) async {
    await app.library.addSavedFood(_oats);
    await openNew(t);
    await pickOats(t);
    await back(t);
    expect(find.textContaining('kcal'), findsNothing);
    expect(find.text(en.unfinishedFood), findsOneWidget);
    await t.tap(find.byIcon(Icons.close));
    await t.pumpAndSettle();
    expect(find.text(en.unfinishedFood), findsNothing);
    expect(
      t
          .widget<ButtonStyleButton>(find.widgetWithText(FilledButton, en.add))
          .enabled,
      isFalse,
    );
  });

  testWidgets('an unfinished ingredient survives a restart', (t) async {
    await app.library.addSavedFood(_oats);
    await openNew(t);
    await tapText(t, en.addIngredient);
    await t.enterText(field(en.mealName), 'Salt');
    await t.enterText(field(en.caloriesKcal), '0');
    await tapText(t, en.save);
    await pickOats(t);
    await t.enterText(field(en.amountG), '70');
    await back(t);
    await back(t);
    await restart(t);

    await app.open(t, const RecipeEditScreen());
    await tapText(t, en.add);
    expect(find.text(en.finishFoodFirst), findsOneWidget);
    expect(app.library.recipes, isEmpty);
    await tapText(t, en.unfinishedFood);
    expect(fieldText(t, en.amountG), '70');
    await tapText(t, en.save);
    expect(find.text(en.unfinishedFood), findsNothing);
    await tapText(t, en.add);
    final oats = app.library.recipes.single.ingredients.last;
    expect(oats.quantity, 0.7);
    expect(oats.foodId, 'f1');
    expect(oats.extraNutrients, {'Fiber': 10});
  });

  testWidgets('a recipe draft of an older version opens', (t) async {
    await app.drafts.save(
      DraftKind.recipe,
      newId: 'new',
      state: {
        'name': 'Old',
        'ingredients': [_recipe().ingredients.first.toJson()],
      },
    );
    await app.open(t, const RecipeEditScreen());
    expect(find.text(en.draftRestored), findsOneWidget);
    await tapText(t, en.add);
    expect(app.library.recipes.single.name, 'Old');
    expect(app.library.recipes.single.servings, null);
    expect(saved().quantity, 2);
  });

  testWidgets('the number of servings is optional and can be removed', (
    t,
  ) async {
    await app.library.addRecipe(_recipe());
    Future<void> edit(String text) async {
      await app.open(t, RecipeEditScreen(recipe: app.library.recipes.single));
      await t.enterText(
        find.widgetWithText(TextField, en.recipeServings),
        text,
      );
      await t.pump();
      await tapText(t, en.save);
    }

    await edit('4');
    expect(app.library.recipes.single.servings, 4);
    for (final wrong in ['0', '-1', 'x', '1000']) {
      await edit(wrong);
      expect(find.text(en.invalidValue), findsWidgets);
      expect(app.library.recipes.single.servings, 4);
      await back(t);
      await app.drafts.remove(draftKey(DraftKind.recipe, recordId: 'r'));
    }
    await edit('');
    expect(app.library.recipes.single.servings, null);
    expect(app.library.recipes.single.toJson(), _recipe().toJson());
  });

  // ── Logging a recipe ──────────────────────────

  final eaten = find.widgetWithText(TextField, en.eatenAmount);
  // Rice is in grams, beans are in servings.
  final rice = find.widgetWithText(TextField, en.amountG);
  final beans = find.widgetWithText(TextField, en.quantityLabel);

  String textOf(WidgetTester t, Finder finder) =>
      t.widget<TextField>(finder).controller!.text;

  Future<void> use(WidgetTester t, Recipe recipe, {FormDraft? draft}) =>
      app.open(
        t,
        Scaffold(
          body: UseRecipeSheet(recipe: recipe, draft: draft),
        ),
      );

  Future<void> type(WidgetTester t, Finder finder, String text) async {
    await t.enterText(finder, text);
    await t.pumpAndSettle();
  }

  bool canLog(WidgetTester t) => t
      .widget<ButtonStyleButton>(
        find.widgetWithText(FilledButton, en.logRecipe),
      )
      .enabled;

  String after(WidgetTester t) => t
      .widgetList<Text>(
        find.descendant(
          of: find.byKey(const ValueKey('remaining_after')),
          matching: find.byType(Text),
        ),
      )
      .elementAt(1)
      .data!;

  testWidgets('1 of 4 servings of 1200 kcal adds 300 kcal', (t) async {
    final recipe = _recipe(servings: 4);
    await app.library.addRecipe(recipe);
    await use(t, recipe);
    expect(textOf(t, eaten), '1');
    expect(textOf(t, rice), '50');
    expect(after(t), '1700 kcal');
    await tapText(t, en.logRecipe);
    expect(logged().calories, 300);
    expect(logged().items.map((i) => i.quantity), [0.5, 0.5]);
    expect(logged().extraNutrients, {'Fiber': 2});
    expect(app.library.recipes.single.toJson(), recipe.toJson());
  });

  testWidgets('without servings the whole recipe is the start', (t) async {
    await use(t, _recipe());
    expect(textOf(t, eaten), '1');
    expect(after(t), '800 kcal');
    await tapText(t, '1/4');
    expect(textOf(t, eaten), '0.25');
    expect(after(t), '1700 kcal');
    await tapText(t, '1/2');
    expect(after(t), '1400 kcal');
    await tapText(t, en.wholeRecipe);
    expect(after(t), '800 kcal');
    await type(t, eaten, '1,5');
    await tapText(t, en.logRecipe);
    expect(logged().calories, 1800);
  });

  testWidgets('the shortcuts are parts of the whole recipe', (t) async {
    await use(t, _recipe(servings: 6));
    for (final (text, amount, left) in [
      ('1/4', '1.5', '1700 kcal'),
      ('1/2', '3', '1400 kcal'),
      (en.wholeRecipe, '6', '800 kcal'),
    ]) {
      await tapText(t, text);
      expect(textOf(t, eaten), amount);
      expect(after(t), left);
    }
  });

  testWidgets('a changed ingredient is scaled from its new value', (t) async {
    await use(t, _recipe(servings: 4));
    await type(t, rice, '80'); // instead of 50
    expect(textOf(t, eaten), '1');
    expect(textOf(t, beans), '0.5');
    await type(t, eaten, '2');
    expect(textOf(t, rice), '160');
    expect(textOf(t, beans), '1');
    await tapText(t, en.unitServing);
    await type(t, eaten, '3');
    expect(beans, findsNWidgets(2)); // both in servings now
    expect(textOf(t, beans.first), '2.4');
    await tapText(t, en.logRecipe);
    expect(logged().items.first.quantity, closeTo(2.4, 1e-9));
    expect(logged().items.last.quantity, 1.5);
  });

  testWidgets('an ingredient that was left out stays out', (t) async {
    await use(t, _recipe(servings: 4));
    await type(t, rice, '');
    await type(t, beans, '0');
    expect(canLog(t), isFalse);
    await type(t, eaten, '2');
    expect(textOf(t, rice), '');
    expect(textOf(t, beans), '0');
    await type(t, beans, '1');
    await tapText(t, en.logRecipe);
    expect(logged().items.single.name, 'Beans');
  });

  testWidgets('an empty, zero or unreadable amount loses nothing', (t) async {
    await use(t, _recipe(servings: 4));
    for (final text in ['', '0', '0,', 'x', '-1', '99999']) {
      await type(t, eaten, text);
      expect(canLog(t), isFalse, reason: text);
      expect(textOf(t, rice), '50', reason: text);
      expect(textOf(t, beans), '0.5', reason: text);
    }
    await type(t, eaten, '2');
    expect(canLog(t), isTrue);
    expect(textOf(t, rice), '100');
  });

  testWidgets('scaling does not add up rounding errors', (t) async {
    await use(t, _recipe(servings: 3, rice: 1 / 3));
    for (var i = 0; i < 20; i++) {
      for (final text in ['0,007', '7', '0,3', '11']) {
        await t.enterText(eaten, text);
      }
    }
    await type(t, eaten, '3');
    await tapText(t, en.logRecipe);
    expect(logged().items.first.quantity, 1 / 3);
    expect(logged().items.last.quantity, 2);
  });

  // ── Drafts of a recipe being logged ───────────

  testWidgets('a draft keeps the amount and goes on scaling', (t) async {
    final recipe = _recipe(servings: 4);
    await use(t, recipe);
    await type(t, rice, '80');
    await type(t, eaten, '2');
    await type(t, eaten, ''); // the ingredients are still for 2
    await back(t);
    await restart(t);
    await use(t, recipe);
    expect(textOf(t, eaten), '');
    expect(textOf(t, rice), '160');
    await type(t, eaten, '1');
    expect(textOf(t, rice), '80');
    expect(textOf(t, beans), '0.5');
    await tapText(t, en.clearDraft);
    expect(textOf(t, rice), '50');
    await tapText(t, en.undo);
    expect(textOf(t, rice), '80');
  });

  testWidgets('going back to the first amount leaves no draft', (t) async {
    await use(t, _recipe(servings: 3));
    await type(t, eaten, '2');
    await type(t, eaten, '1');
    await back(t);
    expect(find.text(en.draftKept), findsNothing);
    expect(app.drafts.unfinishedMeals(app.nutrition), isEmpty);
  });

  /// As written before the amount existed.
  Future<void> saveOldDraft() => app.drafts.save(
    DraftKind.recipeMeal,
    day: DateTime(2026, 6),
    recordId: 'r',
    newId: 'new',
    state: {
      'name': 'Pilaf',
      'recipe': _recipe().toJson(),
      'type': 'lunch',
      'time': [12, 30],
      'quantities': {
        'i1': {
          'text': '150',
          'original': 2.0,
          'grams': true,
          'serving': {'text': '100', 'original': 100.0},
        },
        'i2': {'text': '2', 'original': 2.0},
      },
    },
  );

  for (final (servings, amount) in [(null, '1'), (4.0, '4')]) {
    testWidgets('an old draft keeps its quantities, servings: $servings', (
      t,
    ) async {
      await saveOldDraft();
      await use(t, _recipe(servings: servings));
      expect(textOf(t, eaten), amount);
      expect(textOf(t, rice), '150');
      expect(textOf(t, beans), '2');
      await tapText(t, '1/2');
      expect(textOf(t, rice), '75');
      await tapText(t, en.wholeRecipe);
      await tapText(t, en.logRecipe);
      expect(logged().calories, 1000);
    });
  }

  testWidgets('a draft follows a changed number of servings', (t) async {
    await use(t, _recipe(servings: 4));
    await type(t, eaten, '2');
    await back(t);
    await use(t, _recipe(servings: 6));
    expect(textOf(t, eaten), '3'); // still one half
    expect(textOf(t, rice), '100');
    await back(t);
    await use(t, _recipe());
    expect(textOf(t, eaten), '0.5');
    expect(textOf(t, rice), '100');
  });

  testWidgets('an ingredient added since the draft is scaled too', (t) async {
    final recipe = _recipe(servings: 4);
    await use(t, recipe.copyWith(ingredients: [recipe.ingredients.first]));
    await type(t, eaten, '2');
    await back(t);
    await use(t, recipe);
    expect(textOf(t, rice), '100');
    expect(textOf(t, beans), '1');
  });

  // ── Records without servings ──────────────────

  test('a wrong number of servings does not damage a recipe', () {
    for (final wrong in [0, -2, 'x', 1e9, null]) {
      final json = _recipe().toJson()..['servings'] = wrong;
      expect(Recipe.fromJson(json).servings, null, reason: '$wrong');
    }
    expect(_recipe().toJson(), isNot(contains('servings')));
    expect(_recipe(servings: 4).copyWith(name: 'x').servings, 4);
  });

  test('a backup keeps the servings, and one without them loads', () async {
    Future<void> restore(Object backup) => restoreBackup(
      jsonEncode(backup),
      nutrition: app.nutrition,
      library: app.library,
      workout: app.workout,
    );
    await app.library.addRecipe(_recipe(servings: 4));
    final backup = app.storage.buildBackupMap();
    await app.library.deleteRecipe('r');
    await restore(backup);
    expect(app.library.recipes.single.servings, 4);

    await restore({
      ...backup,
      'recipes': [_recipe().toJson()],
    });
    expect(app.library.recipes.single.servings, null);
    expect(app.library.recipes.single.totalCalories, 1200);
  });

  // ── Lists of the food picker ──────────────────

  group('the lists of the picker', () {
    Meal eatenMeal(String name, int day) => Meal(
      id: '$name$day',
      name: name,
      calories: 100,
      protein: 1,
      carbs: 1,
      fat: 1,
      timestamp: _now,
      mealType: MealType.lunch,
    );

    /// F0 to F7 are recent, Often was eaten twice before them.
    Future<void> eat() async {
      for (final day in [1, 2]) {
        await app.nutrition.addMeal(
          eatenMeal('Often', day),
          day: DateTime(2026, 5, 10 + day),
        );
      }
      for (var i = 0; i < 8; i++) {
        await app.nutrition.addMeal(
          eatenMeal('F$i', i),
          day: DateTime(2026, 5, 20 + i),
        );
      }
    }

    testWidgets('fold, are remembered and do not affect the search', (t) async {
      await eat();
      await app.open(t, const AddEditMealScreen());
      await tapText(t, en.pickFromFoods);
      expect(find.text('F0'), findsOneWidget);
      expect(find.text('Often'), findsOneWidget);
      await tapText(t, en.recentFoods);
      expect(find.text('F0'), findsNothing);
      expect(find.text('Often'), findsOneWidget);
      await t.enterText(find.byType(TextField).last, 'F');
      await t.pumpAndSettle();
      expect(find.text('F0'), findsOneWidget);
      await restart(t);

      for (final screen in [
        const RecipeEditScreen(),
        const AddMealGroupScreen(),
      ]) {
        await app.open(t, screen);
        await tapText(t, en.pickFromFoods);
        expect(find.text('F0'), findsNothing);
        expect(find.text('Often'), findsOneWidget);
        await t.pumpWidget(const SizedBox());
      }
      await app.open(t, const AddEditMealScreen());
      await tapText(t, en.pickFromFoods);
      await tapText(t, en.frequentFoods);
      expect(find.text('Often'), findsNothing);
      await tapText(t, en.recentFoods);
      expect(find.text('F0'), findsOneWidget);
      expect(app.storage.buildBackupMap().keys, isNot(contains('collapsed')));
    });

    testWidgets('stay as they are when that cannot be stored', (t) async {
      final prefs = PhonePrefs.install();
      app = await TestApp.create(clock: () => _now);
      await eat();
      await app.open(t, const AddEditMealScreen());
      await tapText(t, en.pickFromFoods);
      prefs.fails = (key) => key == 'collapsed_food_lists';
      await tapText(t, en.recentFoods);
      expect(find.text(en.changeNotSaved), findsOneWidget);
      await tapText(t, 'OK');
      expect(find.text('F0'), findsOneWidget);
    });
  });
}
