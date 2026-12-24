import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/l10n/app_localizations.dart';
import 'package:kalori_takip/main.dart';
import 'package:kalori_takip/models/cooked_dish.dart';
import 'package:kalori_takip/models/daily_log.dart';
import 'package:kalori_takip/models/exercise_log.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/recipe.dart';
import 'package:kalori_takip/models/saved_food.dart';
import 'package:kalori_takip/models/vessel.dart';
import 'package:kalori_takip/screens/add_edit_meal_screen.dart';
import 'package:kalori_takip/screens/add_meal_group_screen.dart';
import 'package:kalori_takip/screens/cook_recipe_screen.dart';
import 'package:kalori_takip/screens/dashboard_screen.dart';
import 'package:kalori_takip/screens/dishes_tab.dart';
import 'package:kalori_takip/screens/eat_dish_sheet.dart';
import 'package:kalori_takip/screens/exercise_stats_screen.dart';
import 'package:kalori_takip/screens/foods_screen.dart';
import 'package:kalori_takip/screens/recipe_edit_screen.dart';
import 'package:kalori_takip/screens/saved_food_edit_screen.dart';
import 'package:kalori_takip/screens/settings_screen.dart';
import 'package:kalori_takip/screens/stats_screen.dart';
import 'package:kalori_takip/screens/use_recipe_sheet.dart';
import 'package:kalori_takip/screens/vessels_screen.dart';
import 'package:kalori_takip/screens/weight_history_screen.dart';
import 'package:kalori_takip/screens/workout_screen.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:kalori_takip/widgets/week_summary_card.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

final _now = DateTime(2026, 12, 24, 10);

MealItem _item(String id) => MealItem(
  id: id,
  name: 'Wholemeal bread with sunflower seeds',
  calories: 250,
  protein: 9,
  carbs: 43,
  fat: 4,
  quantity: 1.5,
);

Meal _meal(String id, MealType type, {List<MealItem> items = const []}) => Meal(
  id: id,
  name: 'Wholemeal bread with sunflower seeds',
  calories: 1250.5,
  protein: 109.5,
  carbs: 143.5,
  fat: 54.5,
  timestamp: _now,
  mealTime: const TimeOfDay(hour: 8, minute: 0),
  mealType: type,
  extraNutrients: const {'Fiber': 12.5},
  items: items,
);

final _food = SavedFood(
  id: 'f',
  name: 'Wholemeal bread with sunflower seeds',
  calories: 250,
  protein: 9,
  carbs: 43,
  fat: 4,
  createdAt: _now,
);

final _recipe = Recipe(
  id: 'r',
  name: 'Lentil soup with vegetables and lemon',
  servings: 4,
  ingredients: const [
    RecipeIngredient(
      id: 'i',
      name: 'Red lentils from the market',
      calories: 350,
      protein: 25,
      carbs: 60,
      fat: 1,
      quantity: 2,
    ),
  ],
  createdAt: _now,
);

final _dish = CookedDish(
  id: 'd',
  name: _recipe.name,
  ingredients: _recipe.ingredients,
  cookedAt: _now,
  weight: (grams: 2412.5, part: 1),
  bowls: 7.5,
);

/// The words of [paragraph] that go on in the next line.
List<String> brokenWords(RenderParagraph paragraph) {
  final text = paragraph.text.toPlainText();
  return [
    for (final word in RegExp(r'\S+').allMatches(text))
      if ({
            for (final box in paragraph.getBoxesForSelection(
              TextSelection(baseOffset: word.start, extentOffset: word.end),
            ))
              box.top.round(),
          }.length >
          1)
        word[0]!,
  ];
}

/// Every screen on a small phone with a large font: nothing may overflow.
void main() {
  late TestApp app;

  // The test font is far wider than the real one.
  setUpAll(() async {
    final fonts =
        '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    final loader = FontLoader('Roboto');
    for (final file in Directory(fonts).listSync().whereType<File>()) {
      if (RegExp(
        r'roboto-(regular|medium|bold)\.ttf$',
        caseSensitive: false,
      ).hasMatch(file.path)) {
        final bytes = file.readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
    }
    await loader.load();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    app = await TestApp.create(clock: () => _now);
    final n = app.nutrition;
    await n.updateDefaultGoals(
      const DailyGoals(calories: 2000, protein: 100, carbs: 250, fat: 60),
    );
    for (var back = 0; back < 20; back++) {
      final day = DateTime(2026, 12, 24 - back);
      for (final type in MealType.values.take(back == 0 ? 5 : 2)) {
        await n.addMeal(
          _meal(
            '$back$type',
            type,
            items: type == MealType.lunch ? [_item('i'), _item('j')] : const [],
          ),
          day: day,
        );
      }
      await n.saveWeight(100.5 + back / 10, day: day);
      await app.workout.addEntry(
        ExerciseEntry(
          id: '$back',
          name: 'Incline dumbbell bench press',
          sets: const [ExerciseSet(reps: 12, weightKg: 102.5)],
          timestamp: day,
        ),
        day: day,
      );
    }
    await n.updateWorkoutType(WorkoutType.push);
    await n.addWater(1500);
    await app.library.addSavedFood(_food);
    await app.library.addRecipe(_recipe);
    await app.library.addDish(_dish);
    await app.library.saveVessel(
      const Vessel(id: 'v', name: 'Large enamelled soup pot', grams: 912.5),
    );
  });

  final screens = <String, Widget Function()>{
    'today': () => const DashboardScreen(),
    'foods': () => const FoodsScreen(),
    'workout': () => const WorkoutScreen(),
    'stats': () => const StatsScreen(),
    'settings': () => const SettingsScreen(),
    'add meal': () => const AddEditMealScreen(),
    'edit meal': () => AddEditMealScreen(meal: _meal('0', MealType.snack)),
    'meal group': () => AddMealGroupScreen(
      meal: _meal('0', MealType.lunch, items: [_item('i'), _item('j')]),
    ),
    'recipe': () => RecipeEditScreen(recipe: _recipe),
    'use recipe': () => Scaffold(body: UseRecipeSheet(recipe: _recipe)),
    'cook': () => CookRecipeScreen(recipe: _recipe),
    'eat dish': () => Scaffold(body: EatDishSheet(dish: _dish)),
    'eat unweighed dish': () => Scaffold(
      body: EatDishSheet(
        dish: CookedDish(
          id: 'e',
          name: _dish.name,
          ingredients: _dish.ingredients,
          cookedAt: _now,
        ),
      ),
    ),
    'dishes': () => const Scaffold(body: DishesTab()),
    'vessels': () => const VesselsScreen(),
    'food': () => SavedFoodEditScreen(food: _food),
    'weights': () => const WeightHistoryScreen(),
    'exercise': () =>
        const ExerciseStatsScreen(exerciseName: 'Incline dumbbell bench press'),
  };

  Widget provide(Widget child) => MultiProvider(
    providers: [
      Provider<StorageService>.value(value: app.storage),
      ChangeNotifierProvider.value(value: app.nutrition),
      ChangeNotifierProvider.value(value: app.library),
      ChangeNotifierProvider.value(value: app.workout),
      ChangeNotifierProvider.value(value: app.drafts),
      ChangeNotifierProvider.value(value: app.autoBackup),
    ],
    child: child,
  );

  void smallPhone(WidgetTester t, double scale) {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 640);
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  }

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('fits a small phone with a large font: $locale', (t) async {
      smallPhone(t, 1.6);
      final problems = <String>{};
      final onError = FlutterError.onError;
      var screen = '';
      FlutterError.onError = (details) => problems.add(
        '$screen: ${details.exceptionAsString().split('\n').first} '
        '${RegExp(r'lib/[^ )]*').firstMatch(details.toString())?[0]}',
      );
      for (final MapEntry(:key, :value) in screens.entries) {
        screen = key;
        await t.pumpWidget(
          provide(
            MaterialApp(
              key: UniqueKey(),
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: value(),
            ),
          ),
        );
        await t.pump(const Duration(milliseconds: 500));
        for (var i = 0; i < 12; i++) {
          await t.dragFrom(const Offset(4, 500), const Offset(0, -400));
          await t.pump(const Duration(milliseconds: 100));
        }
      }
      await t.pumpWidget(const SizedBox());
      FlutterError.onError = onError;
      expect(problems, isEmpty);
    });
  }

  testWidgets('no word of a tab name is broken', (t) async {
    for (final scale in [1.0, 2.0]) {
      for (final locale in AppLocalizations.supportedLocales) {
        smallPhone(t, scale);
        t.platformDispatcher.localesTestValue = [locale];
        addTearDown(t.platformDispatcher.clearLocalesTestValue);
        await t.pumpWidget(provide(KaloriTakipApp(key: UniqueKey())));
        await t.pump(const Duration(seconds: 1));
        final labels = find.descendant(
          of: find.byType(NavigationBar),
          matching: find.byType(RichText),
        );
        for (final element in labels.evaluate()) {
          final paragraph = element.renderObject! as RenderParagraph;
          expect(brokenWords(paragraph), isEmpty, reason: '$locale x$scale');
        }
      }
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('no word of the week card is broken', (t) async {
    for (final locale in AppLocalizations.supportedLocales) {
      smallPhone(t, 1.5);
      await t.pumpWidget(
        provide(
          MaterialApp(
            key: UniqueKey(),
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: WeekSummaryCard(),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final texts = find.descendant(
        of: find.byType(WeekSummaryCard),
        matching: find.byType(RichText),
      );
      for (final element in texts.evaluate()) {
        final paragraph = element.renderObject! as RenderParagraph;
        expect(brokenWords(paragraph), isEmpty, reason: '$locale');
      }
    }
  });
}
