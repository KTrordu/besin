import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/recipe.dart';
import 'package:kalori_takip/models/saved_food.dart';
import 'package:kalori_takip/screens/add_meal_group_screen.dart';
import 'package:kalori_takip/screens/recipe_edit_screen.dart';
import 'package:kalori_takip/screens/use_recipe_sheet.dart';
import 'package:kalori_takip/widgets/barcode_scan_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

final _oats = SavedFood(
  id: 'f1',
  name: 'Oats',
  calories: 400,
  protein: 12,
  carbs: 60,
  fat: 8,
  barcode: '869000',
  extraNutrients: const {'Fiber': 10},
  createdAt: DateTime(2026),
);

http.Response _product(Map<String, dynamic> nutriments, {String? serving}) =>
    http.Response(
      jsonEncode({
        'status': 1,
        'product': {
          'product_name': 'Muesli',
          'nutriments': nutriments,
          'serving_size': ?serving,
        },
      }),
      200,
    );

void main() {
  late TestApp app;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    app = await TestApp.create();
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

  Meal logged() => app.nutrition.currentDailyLog.meals.single;

  Future<void> tapText(WidgetTester t, String text) async {
    await t.tap(find.text(text).last);
    await t.pumpAndSettle();
  }

  Future<void> pickOats(WidgetTester t) async {
    await tapText(t, en.pickFromFoods);
    if (find.text('Oats').evaluate().isEmpty) {
      await tapText(t, en.categoryGeneral);
    }
    await tapText(t, 'Oats');
  }

  /// Taps the scan button in the item form and "scans" [code].
  Future<void> scan(WidgetTester t, String code, http.Response reply) =>
      http.runWithClient(() async {
        await t.tap(find.text(en.barcodeScan));
        await t.pumpAndSettle();
        Navigator.of(t.element(find.byType(BarcodeScanPage))).pop(code);
        await t.pumpAndSettle();
      }, () => MockClient((_) async => reply));

  // ── B-14: custom nutrients in groups and recipes ──

  testWidgets('a saved food keeps its custom nutrients in a group', (t) async {
    await app.library.addSavedFood(_oats);
    await app.open(t, const AddMealGroupScreen());
    await t.enterText(find.byType(TextField).first, 'Bowl');
    await pickOats(t);
    await t.enterText(field(en.quantityLabel), '1,5');
    await tapText(t, en.save);
    await tapText(t, en.add);

    expect(logged().extraNutrients, {'Fiber': 15});
    expect(app.nutrition.currentDailyLog.totalExtraNutrients['Fiber'], 15);
  });

  testWidgets('a recipe carries custom nutrients into the meal', (t) async {
    await app.library.addSavedFood(_oats);
    await app.open(t, const RecipeEditScreen());
    await t.enterText(find.byType(TextField).first, 'Granola');
    await pickOats(t);
    await tapText(t, en.save);
    // Editing the ingredient must not drop them either.
    await tapText(t, 'Oats');
    await t.enterText(field(en.quantityLabel), '0,5');
    await tapText(t, en.save);
    await tapText(t, en.add);

    final recipe = Recipe.fromJson(app.library.recipes.single.toJson());
    await app.open(t, Scaffold(body: UseRecipeSheet(recipe: recipe)));
    await tapText(t, en.logRecipe);
    expect(logged().extraNutrients, {'Fiber': 5});
  });

  testWidgets('B-33: a recipe without calories can be logged', (t) async {
    RecipeIngredient free(String name) => RecipeIngredient(
      id: name,
      name: name,
      calories: 0,
      protein: 0,
      carbs: 0,
      fat: 0,
    );
    final recipe = Recipe(
      id: 'tea',
      name: 'Tea',
      ingredients: [free('Water'), free('Leaves')],
      createdAt: DateTime(2026),
    );
    await app.open(t, Scaffold(body: UseRecipeSheet(recipe: recipe)));
    bool enabled() => t
        .widget<ButtonStyleButton>(
          find.ancestor(
            of: find.text(en.logRecipe),
            matching: find.bySubtype<ButtonStyleButton>(),
          ),
        )
        .enabled;
    final amounts = find.widgetWithText(TextField, en.quantityLabel);

    // Nothing would be left of the meal.
    await t.enterText(amounts.first, '0');
    await t.enterText(amounts.last, '');
    await t.pump();
    expect(enabled(), isFalse);

    await t.enterText(amounts.last, '1');
    await t.pump();
    expect(enabled(), isTrue);
    await tapText(t, en.logRecipe);
    expect(logged().calories, 0);
    expect(logged().items.single.name, 'Leaves');
  });

  testWidgets('scanning a saved food replaces the nutrients of the old one', (
    t,
  ) async {
    await app.library.addSavedFood(_oats);
    await app.open(t, const AddMealGroupScreen());
    await t.enterText(find.byType(TextField).first, 'Bowl');
    await tapText(t, en.addItem);
    await scan(t, '869000', http.Response('', 500));
    expect(find.text(en.scanRefFromFavorites('1')), findsOneWidget);
    await tapText(t, en.save);

    await tapText(t, 'Oats');
    await scan(t, '111', _product({'energy-kcal_100g': 370}));
    await tapText(t, en.save);
    await tapText(t, en.add);
    expect(logged().calories, 370);
    expect(logged().extraNutrients, isEmpty);
  });

  // ── B-13: what the scanned values refer to ────

  testWidgets('the item form says that values are per 100 g', (t) async {
    await app.open(t, const AddMealGroupScreen());
    await tapText(t, en.addItem);
    await scan(t, '111', _product({'energy-kcal_100g': 370}));
    expect(fieldText(t, en.caloriesKcal), '370');
    expect(find.text(en.scanRefFromApi), findsOneWidget);
  });

  testWidgets('the item form says that values are per serving', (t) async {
    await app.open(t, const AddMealGroupScreen());
    await tapText(t, en.addItem);
    await scan(
      t,
      '111',
      _product({'energy-kcal_serving': 120}, serving: '30 g'),
    );
    expect(find.text(en.scanRefFromServing('30 g')), findsOneWidget);
  });

  // ── B-18: messages must be visible above the sheet ──

  for (final (status, message) in [
    (404, en.productNotFound),
    (503, en.barcodeServiceError),
  ]) {
    testWidgets('HTTP $status is reported inside the item form', (t) async {
      await app.open(t, const AddMealGroupScreen());
      await tapText(t, en.addItem);
      await scan(t, '111', http.Response('{}', status));
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(message),
        ),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsNothing);
    });
  }

  testWidgets('the item form still fits a phone with the keyboard open', (
    t,
  ) async {
    await app.open(t, const AddMealGroupScreen());
    await tapText(t, en.addItem);
    await scan(t, '111', http.Response('{}', 404));
    t.view.physicalSize = const Size(360, 640);
    t.view.viewInsets = const FakeViewPadding(bottom: 300);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
