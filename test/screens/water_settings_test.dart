import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/screens/settings_screen.dart';
import 'package:kalori_takip/screens/stats_screen.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

class _FailingStorage extends StorageService {
  bool failing = false;

  @override
  Future<bool> writeValue(String key, Object value) async =>
      failing ? false : super.writeValue(key, value);
}

void main() {
  late TestApp app;
  late _FailingStorage storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = _FailingStorage();
    app = await TestApp.create(storage: storage);
  });

  Future<void> tapText(WidgetTester t, String text) async {
    await t.ensureVisible(find.text(text));
    await t.pumpAndSettle();
    await t.tap(find.text(text));
    await t.pumpAndSettle();
  }

  Future<void> saveWater(WidgetTester t, String goal, String glass) async {
    await t.enterText(field(en.waterGoalMl), goal);
    await t.enterText(field(en.waterGlassMl), glass);
    await tapText(t, en.saveGoals);
  }

  testWidgets('without the setting it is 2000 and 250 ml', (t) async {
    await app.pump(t, const SettingsScreen());
    expect(fieldText(t, en.waterGoalMl), '2000');
    expect(fieldText(t, en.waterGlassMl), '250');
    await app.openDashboard(t);
    expect(find.text('0 / 2000 ml'), findsOneWidget);
    expect(find.text('+250 ml'), findsOneWidget);
  });

  testWidgets('Today and the statistics use the new values', (t) async {
    await app.pump(t, const SettingsScreen());
    await saveWater(t, '1500', '300');
    await t.pump(const Duration(seconds: 3));

    await app.openDashboard(t);
    await tapOn(t, find.text('+300 ml'));
    expect(find.text('300 / 1500 ml'), findsOneWidget);
    expect(find.text(en.waterRemaining(1200)), findsOneWidget);
    await tapOn(t, find.text('-300 ml'));
    expect(find.text('0 / 1500 ml'), findsOneWidget);

    await app.nutrition.addWater(1500);
    await t.pumpWidget(const SizedBox());
    await app.pump(t, const StatsScreen());
    expect(find.text('≥ 1500 ml / day'), findsOneWidget);
    expect(find.text(en.daysCount(1)), findsWidgets);

    // An open statistics screen follows a change of the goal alone.
    await app.nutrition.updateDefaultGoals(
      app.nutrition.defaultGoals,
      waterGoalMl: 1600,
      waterGlassMl: 300,
    );
    await t.pumpAndSettle();
    expect(find.text('≥ 1600 ml / day'), findsOneWidget);

    final reopened = await TestApp.create();
    expect(reopened.nutrition.waterGoalMl, 1600);
    expect(reopened.nutrition.waterGlassMl, 300);
  });

  testWidgets('values that make no sense are refused', (t) async {
    await app.pump(t, const SettingsScreen());
    for (final goal in ['0', '99', '10001', '1500,5', 'abc', '']) {
      await saveWater(t, goal, '250');
      expect(app.nutrition.waterGoalMl, 2000, reason: goal);
    }
    await saveWater(t, '2000', '2001');
    expect(find.text(en.valueBetween(10, 2000)), findsOneWidget);
    expect(app.nutrition.waterGlassMl, 250);
  });

  testWidgets('a value that cannot be written is reported', (t) async {
    await app.pump(t, const SettingsScreen());
    storage.failing = true;
    await saveWater(t, '1500', '300');
    expect(find.text(en.changeNotSaved), findsOneWidget);
    expect(app.nutrition.waterGoalMl, 2000);
  });

  testWidgets('the water card fits a small phone with a large font', (t) async {
    await app.nutrition.updateDefaultGoals(
      app.nutrition.defaultGoals,
      waterGoalMl: 10000,
      waterGlassMl: 2000,
    );
    await app.nutrition.addWater(2000);
    await app.openDashboard(t);
    t.view.physicalSize = const Size(320, 568);
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await settle(t);
    await t.dragUntilVisible(
      find.text('+2000 ml'),
      find.byType(CustomScrollView),
      const Offset(0, -150),
    );
    expect(t.takeException(), isNull);
  });

  group('backup', () {
    late Directory documents;
    setUp(() => documents = Directory.systemTemp.createTempSync('besin_test'));
    tearDown(() => documents.deleteSync(recursive: true));

    test('carries both, and one without them keeps the current ones', () async {
      SharedPreferences.setMockInitialValues({});
      final s = StorageService(documentsDirectory: () async => documents);
      await s.ensureInitialized();
      expect(s.buildBackupMap(), containsPair('waterGoalMl', 2000));
      await s.writeValue('water_goal_ml', 1500);
      await s.writeValue('water_glass_ml', 300);
      final backup = s.buildBackupMap();
      await s.writeValue('water_goal_ml', 3000);
      await s.writeValue('water_glass_ml', 500);

      await s.importDataFromJson(jsonEncode({'version': 2, 'dailyLogs': {}}));
      expect([s.loadWaterGoalMl(), s.loadWaterGlassMl()], [3000, 500]);

      await s.importDataFromJson(jsonEncode(backup));
      expect([s.loadWaterGoalMl(), s.loadWaterGlassMl()], [1500, 300]);
    });

    test('with an impossible value is refused as a whole', () async {
      SharedPreferences.setMockInitialValues({});
      final s = StorageService(documentsDirectory: () async => documents);
      await s.ensureInitialized();
      for (final value in [0, -5, 10001, 1500.5, '2000', null]) {
        await expectLater(
          s.importDataFromJson(
            jsonEncode({'version': 2, 'trackFat': false, 'waterGoalMl': value}),
          ),
          throwsFormatException,
        );
      }
      expect(await s.loadTrackFat(), isTrue);
    });
  });
}
