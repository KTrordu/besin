import 'dart:convert';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kalori_takip/models/daily_log.dart';
import 'package:kalori_takip/models/food_category.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/saved_food.dart';
import 'package:kalori_takip/screens/add_edit_meal_screen.dart';
import 'package:kalori_takip/screens/dashboard_screen.dart';
import 'package:kalori_takip/screens/foods_screen.dart';
import 'package:kalori_takip/screens/saved_food_edit_screen.dart';
import 'package:kalori_takip/screens/stats_screen.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:kalori_takip/utils/days.dart';
import 'package:kalori_takip/widgets/barcode_scan_page.dart';
import 'package:kalori_takip/widgets/date_selector.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

class _FailingStorage extends StorageService {
  bool failing = false;

  @override
  Future<bool> writeValue(String key, Object value) async =>
      failing ? false : super.writeValue(key, value);
}

Meal _meal({
  String id = '1',
  String? barcode,
  double calories = 300,
  Map<String, double> extra = const {},
}) => Meal(
  id: id,
  name: 'Oats',
  calories: calories,
  protein: 10,
  carbs: 50,
  fat: 5,
  timestamp: DateTime(2026, 12, 24, 8),
  mealTime: const TimeOfDay(hour: 8, minute: 0),
  mealType: MealType.breakfast,
  barcode: barcode,
  extraNutrients: extra,
);

void main() {
  late TestApp app;
  late _FailingStorage storage;
  late DateTime now;

  setUp(() async {
    now = DateTime(2026, 12, 24, 10);
    SharedPreferences.setMockInitialValues({
      'custom_nutrients': jsonEncode(['Fiber']),
    });
    storage = _FailingStorage();
    app = await TestApp.create(storage: storage, clock: () => now);
    const channel = MethodChannel(
      'dev.steenbakker.mobile_scanner/scanner/method',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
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

  Future<void> scan(WidgetTester t, http.Response reply) =>
      http.runWithClient(() async {
        final button = find.byWidgetPredicate(
          (w) =>
              w is Text && [en.barcodeScan, en.barcodeRescan].contains(w.data),
        );
        await t.ensureVisible(button);
        await t.tap(button);
        await t.pumpAndSettle();
        Navigator.of(t.element(find.byType(BarcodeScanPage))).pop('111');
        await t.pumpAndSettle();
      }, () => MockClient((_) async => reply));

  Future<void> tapText(WidgetTester t, String text) async {
    await t.ensureVisible(find.text(text).last);
    await t.pumpAndSettle();
    await t.tap(find.text(text).last);
    await t.pumpAndSettle();
  }

  testWidgets('B-23: a scanned food does not get the custom nutrients of the '
      'food before it', (t) async {
    await app.nutrition.addMeal(_meal(extra: {'Fiber': 9}));
    await app.open(
      t,
      AddEditMealScreen(meal: app.nutrition.currentDailyLog.meals.single),
    );
    expect(fieldText(t, 'Fiber (g)'), '9');
    await scan(
      t,
      http.Response(
        jsonEncode({
          'status': 1,
          'product': {
            'product_name': 'Muesli',
            'nutriments': {'energy-kcal_100g': 400},
          },
        }),
        200,
      ),
    );
    expect(fieldText(t, 'Fiber (g)'), isEmpty);
    await tapText(t, en.save);
    expect(app.nutrition.currentDailyLog.meals.single.extraNutrients, isEmpty);
  });

  testWidgets('B-24: a failed search keeps the barcode the meal had', (
    t,
  ) async {
    await app.nutrition.addMeal(_meal(barcode: '999'));
    await app.open(
      t,
      AddEditMealScreen(meal: app.nutrition.currentDailyLog.meals.single),
    );
    await scan(t, http.Response('', 500));
    await tapText(t, en.save);
    expect(app.nutrition.currentDailyLog.meals.single.barcode, '999');
  });

  test('B-25: a streak goes on after a year', () async {
    await storage.saveDailyLogs({
      for (var i = 0; i < 400; i++)
        dateKey(DateTime(2026, 12, 24 - i)): DailyLog(
          date: DateTime(2026, 12, 24 - i),
          meals: const [],
          goals: DailyGoals.defaultGoals,
          isCheatDay: true,
        ),
    });
    await app.nutrition.init();
    expect(app.nutrition.streakData.currentStreak, 400);
  });

  group('B-26: a food whose category is gone', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({
        'food_categories': jsonEncode([
          const FoodCategory(id: 'c1', name: 'Snacks').toJson(),
        ]),
        'saved_foods': jsonEncode([
          SavedFood(
            id: 'f1',
            name: 'Oats',
            calories: 100,
            protein: 1,
            carbs: 1,
            fat: 1,
            categoryId: 'gone',
            createdAt: now,
          ).toJson(),
        ]),
      });
      app = await TestApp.create();
    });

    testWidgets('is listed under General', (t) async {
      expect(app.library.foodsInCategory(null).single.name, 'Oats');
      await app.pump(t, const FoodsScreen());
      expect(find.text(en.categoryGeneral), findsWidgets);
    });

    testWidgets('can be edited', (t) async {
      await app.open(
        t,
        SavedFoodEditScreen(food: app.library.foodsInCategory(null).single),
      );
      expect(t.takeException(), isNull);
      await tapText(t, en.save);
      expect(app.library.foodsInCategory(null).single.categoryId, isNull);
    });
  });

  testWidgets('B-27: the calendar opens for a day outside its range', (
    t,
  ) async {
    for (final day in [DateTime(2019, 12, 31), DateTime(2040)]) {
      await app.pump(t, DateSelector(date: day, onChanged: (_) {}));
      await t.tap(find.textContaining('${day.year}'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tapText(t, en.cancel);
    }
  });

  testWidgets('B-28: a meal that could not be deleted is reported', (t) async {
    await app.nutrition.addMeal(_meal());
    // The streak banner never stops moving, so pumpAndSettle cannot be used.
    Future<void> tap(Finder finder) async {
      await Scrollable.ensureVisible(t.element(finder), alignment: 0.5);
      await t.pump();
      await t.tap(finder);
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    await app.pump(t, const SizedBox());
    Navigator.of(
      t.element(find.byType(SizedBox).first),
    ).push(MaterialPageRoute<void>(builder: (_) => const DashboardScreen()));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    storage.failing = true;
    await tap(find.byType(PopupMenuButton<String>));
    await tap(find.text(en.delete));
    await tap(find.widgetWithText(FilledButton, en.delete));
    expect(find.text(en.changeNotSaved), findsOneWidget);
    expect(app.nutrition.currentDailyLog.meals, hasLength(1));
  });

  testWidgets('B-29: the charts move on to the new day', (t) async {
    await app.pump(t, const StatsScreen());
    List<int> days() => [
      for (final chart in t.widgetList<BarChart>(find.byType(BarChart)))
        chart.data.barGroups.length,
    ];
    expect(days(), isNotNull);
    expect(find.text('24/12'), findsWidgets);
    now = DateTime(2026, 12, 25, 0, 1);
    await app.nutrition.refreshToday();
    await t.pumpAndSettle();
    expect(find.text('25/12'), findsWidgets);
  });

  testWidgets('B-30: chart labels follow the font size only once', (t) async {
    await app.nutrition.addMeal(_meal());
    await app.pump(
      t,
      MediaQuery(
        data: const MediaQueryData(
          size: Size(800, 2400),
          textScaler: TextScaler.linear(2),
        ),
        child: const StatsScreen(),
      ),
    );
    final label = t.widget<Text>(find.text('24/12').first);
    expect(label.style!.fontSize, lessThan(12));
  });

  testWidgets('B-31: goals of 0 in a backup do not break the statistics', (
    t,
  ) async {
    await app.nutrition.updateDefaultGoals(
      const DailyGoals(calories: 0, protein: 0, carbs: 0, fat: 0),
    );
    await app.nutrition.updateWorkoutType(WorkoutType.push);
    await app.nutrition.addMeal(_meal());
    await app.pump(t, const StatsScreen());
    expect(t.takeException(), isNull);
  });

  testWidgets('B-35: Today survives a change of the streak', (t) async {
    await app.nutrition.updateDefaultGoals(
      const DailyGoals(calories: 2000, protein: 10, carbs: 50, fat: 5),
    );
    await app.nutrition.addMeal(_meal(calories: 2000));
    expect(app.nutrition.streakData.currentStreak, 1);
    await app.openDashboard(t);
    await app.nutrition.deleteMeal('1');
    await settle(t);
    expect(t.takeException(), isNull);
    expect(app.nutrition.streakData.currentStreak, 0);
    await app.nutrition.addMeal(_meal(calories: 2000));
    await settle(t);
    expect(t.takeException(), isNull);
    expect(find.text('Oats'), findsOneWidget);
  });
}
