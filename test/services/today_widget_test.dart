import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/daily_log.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/providers/restore_backup.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:kalori_takip/services/today_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

final _meal = Meal(
  id: 'a',
  name: 'Food',
  calories: 600.4,
  protein: 40,
  carbs: 50,
  fat: 20,
  timestamp: DateTime(2026, 12, 24),
  mealTime: const TimeOfDay(hour: 8, minute: 0),
  mealType: MealType.lunch,
);

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late DateTime now;
  late Directory documents;
  late TestApp app;
  late List<Map<Object?, Object?>> sent;
  late TodayWidgetUpdater updater;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    now = DateTime(2026, 12, 24, 10);
    documents = Directory.systemTemp.createTempSync('besin_widget');
    app = await TestApp.create(
      clock: () => now,
      storage: StorageService(documentsDirectory: () async => documents),
    );
    await app.nutrition.updateDefaultGoals(
      const DailyGoals(calories: 2000, protein: 150, carbs: 200, fat: 60),
    );
    sent = [];
    messenger.setMockMethodCallHandler(TodayWidgetUpdater.channel, (
      call,
    ) async {
      sent.add(call.arguments as Map<Object?, Object?>);
      return null;
    });
    updater = TodayWidgetUpdater(app.nutrition)..start();
    await pumpEventQueue();
  });
  tearDown(() {
    updater.stop();
    messenger.setMockMethodCallHandler(TodayWidgetUpdater.channel, null);
    documents.deleteSync(recursive: true);
  });

  test('sends today at the start', () {
    expect(sent.single, {
      'day': '2026-12-24',
      'caloriesLeft': 2000,
      'calorieGoal': 2000,
      'proteinLeft': 150,
      'proteinGoal': 150,
      'showsProtein': true,
      'water': 0,
      'waterGoal': 2000,
      'defaultCalories': 2000,
      'defaultProtein': 150,
    });
  });

  test('follows meals, water and goals', () async {
    await app.nutrition.addMeal(_meal);
    await pumpEventQueue();
    expect(sent.last['caloriesLeft'], 1400);
    expect(sent.last['proteinLeft'], 110);

    await app.nutrition.deleteMeal('a');
    await pumpEventQueue();
    expect(sent.last['caloriesLeft'], 2000);

    await app.nutrition.addWater(250);
    await pumpEventQueue();
    expect(sent.last['water'], 250);

    await app.nutrition.updateDefaultGoals(
      const DailyGoals(calories: 1800, protein: 120, carbs: 200, fat: 60),
    );
    await pumpEventQueue();
    expect(sent.last['caloriesLeft'], 1800);
    expect(sent.last['defaultCalories'], 1800);
    expect(sent.last['defaultProtein'], 120);
  });

  test(
    'shows today while another day is open, and sends nothing twice',
    () async {
      app.nutrition.selectDate(DateTime(2026, 12, 20));
      await app.nutrition.addMeal(_meal);
      await pumpEventQueue();
      expect(sent, hasLength(1));
    },
  );

  test('moves on to the new day', () async {
    await app.nutrition.addMeal(_meal);
    now = DateTime(2026, 12, 25, 0, 1);
    await app.nutrition.refreshToday();
    await pumpEventQueue();
    expect(sent.last['day'], '2026-12-25');
    expect(sent.last['caloriesLeft'], 2000);
  });

  test('follows a restored backup', () async {
    final log = DailyLog(
      date: DateTime(2026, 12, 24),
      meals: [_meal],
      goals: const DailyGoals(calories: 2500, protein: 150, carbs: 1, fat: 1),
      waterIntake: 750,
    );
    await restoreBackup(
      jsonEncode({
        'version': 2,
        'dailyLogs': {'2026-12-24': log.toJson()},
      }),
      nutrition: app.nutrition,
      library: app.library,
      workout: app.workout,
    );
    await pumpEventQueue();
    expect(sent.last['water'], 750);
    expect(sent.last['caloriesLeft'], 1900);
  });

  test('a failure leaves the record alone and is made up for', () async {
    messenger.setMockMethodCallHandler(
      TodayWidgetUpdater.channel,
      (_) async => throw PlatformException(code: 'broken'),
    );
    await app.nutrition.addMeal(_meal);
    await pumpEventQueue();
    final again = await TestApp.create(clock: () => now);
    expect(again.nutrition.dailyLogOf(now).meals.single.id, 'a');

    messenger.setMockMethodCallHandler(TodayWidgetUpdater.channel, (
      call,
    ) async {
      sent.add(call.arguments as Map<Object?, Object?>);
      return null;
    });
    app.nutrition.selectDate(DateTime(2026, 12, 23)); // any notification
    await pumpEventQueue();
    expect(sent.last['caloriesLeft'], 1400);
  });

  test('stores nothing among the records', () async {
    await app.nutrition.addMeal(_meal);
    await pumpEventQueue();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().where((key) => key.contains('widget')), isEmpty);
  });
}
