import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/screens/settings_screen.dart';
import 'package:kalori_takip/screens/stats_screen.dart';
import 'package:kalori_takip/screens/weight_history_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

final _today = DateTime(2026, 6, 20, 9);

void main() {
  late TestApp app;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    app = await TestApp.create(clock: () => _today);
  });

  List<(DateTime, double)> weights() => [
    for (final w in app.nutrition.weightLogs) (w.date, w.weightKg),
  ];

  Future<void> pickDay(WidgetTester t, String day) async {
    await t.tap(find.byKey(const ValueKey('weight_date')));
    await t.pumpAndSettle();
    await t.tap(find.text(day));
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
  }

  group('provider', () {
    test('adds a past day in date order and survives a restart', () async {
      final p = app.nutrition;
      await p.addOrUpdateWeight(70);
      await p.saveWeight(72.45, day: DateTime(2026, 6, 1, 23, 30));
      expect(weights(), [
        (DateTime(2026, 6, 1), 72.45),
        (DateTime(2026, 6, 20), 70),
      ]);
      await p.init();
      expect(weights().first, (DateTime(2026, 6, 1), 72.45));
    });

    test('keeps one record per day', () async {
      final p = app.nutrition;
      await p.saveWeight(72, day: DateTime(2026, 6, 1));
      await p.saveWeight(71, day: DateTime(2026, 6, 1));
      expect(weights(), [(DateTime(2026, 6, 1), 71)]);
    });

    test('moves a record to another day', () async {
      final p = app.nutrition;
      await p.saveWeight(72, day: DateTime(2026, 6, 1));
      await p.saveWeight(70, day: DateTime(2026, 6, 10));
      await p.saveWeight(
        71,
        day: DateTime(2026, 6, 3),
        replacing: DateTime(2026, 6, 1),
      );
      expect(weights(), [
        (DateTime(2026, 6, 3), 71),
        (DateTime(2026, 6, 10), 70),
      ]);
    });

    test('deletes only the given day', () async {
      final p = app.nutrition;
      await p.saveWeight(72, day: DateTime(2026, 6, 1));
      await p.saveWeight(70, day: DateTime(2026, 6, 10));
      await p.deleteWeight(DateTime(2026, 6, 1));
      await p.init();
      expect(weights(), [(DateTime(2026, 6, 10), 70)]);
    });
  });

  testWidgets('a past weight can be added', (t) async {
    await app.open(t, const WeightHistoryScreen());
    await t.tap(find.text(en.addWeight));
    await t.pumpAndSettle();
    await t.enterText(field(en.bodyWeightKg), 'abc');
    await t.tap(find.text(en.save));
    await t.pumpAndSettle();
    expect(find.text(en.invalidWeightValue), findsOneWidget);
    expect(weights(), isEmpty);

    await t.enterText(field(en.bodyWeightKg), '72,45');
    await pickDay(t, '5');
    await t.tap(find.text(en.save));
    await t.pumpAndSettle();
    expect(weights(), [(DateTime(2026, 6, 5), 72.45)]);
    expect(find.text('72.45 kg'), findsOneWidget);
  });

  testWidgets('a taken day is announced before it is replaced', (t) async {
    await app.nutrition.saveWeight(72, day: DateTime(2026, 6, 5));
    await app.open(t, const WeightHistoryScreen());
    await t.tap(find.text(en.addWeight));
    await t.pumpAndSettle();
    expect(find.text(en.weightDayTaken), findsNothing);
    await pickDay(t, '5');
    expect(find.text(en.weightDayTaken), findsOneWidget);
  });

  testWidgets('a weight can be corrected', (t) async {
    await app.nutrition.saveWeight(72, day: DateTime(2026, 6, 5));
    await app.open(t, const WeightHistoryScreen());
    await t.tap(find.text('72 kg'));
    await t.pumpAndSettle();
    expect(find.text(en.weightDayTaken), findsNothing);
    await t.enterText(field(en.bodyWeightKg), '71');
    await t.tap(find.text(en.save));
    await t.pumpAndSettle();
    expect(weights(), [(DateTime(2026, 6, 5), 71)]);
  });

  testWidgets('deleting a weight asks first', (t) async {
    await app.nutrition.saveWeight(72, day: DateTime(2026, 6, 5));
    await app.open(t, const WeightHistoryScreen());
    await t.tap(find.byTooltip(en.delete));
    await t.pumpAndSettle();
    await t.tap(find.text(en.cancel));
    await t.pumpAndSettle();
    expect(weights(), hasLength(1));

    await t.tap(find.byTooltip(en.delete));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, en.delete));
    await t.pumpAndSettle();
    expect(weights(), isEmpty);
  });

  testWidgets('the settings field follows changes in the history', (t) async {
    await app.nutrition.saveWeight(72, day: DateTime(2026, 6, 5));
    await app.pump(t, const SettingsScreen());
    await t.tap(find.text(en.weightHistory));
    await t.pumpAndSettle();
    await t.tap(find.text('72 kg'));
    await t.pumpAndSettle();
    await t.enterText(field(en.bodyWeightKg), '71');
    await t.tap(find.text(en.save));
    await t.pumpAndSettle();
    await t.pageBack();
    await t.pumpAndSettle();
    expect(fieldText(t, en.todayWeight), '71');
  });

  testWidgets('the chart spaces weights by date', (t) async {
    await app.nutrition.saveWeight(72, day: DateTime(2026, 3, 1));
    await app.nutrition.saveWeight(71, day: DateTime(2026, 3, 2));
    await app.nutrition.saveWeight(70, day: DateTime(2026, 6, 9));
    await app.pump(t, const StatsScreen());
    final chart = t.widget<LineChart>(find.byType(LineChart));
    expect(chart.data.lineBarsData.single.spots, const [
      FlSpot(0, 72),
      FlSpot(1, 71),
      FlSpot(100, 70),
    ]);
  });
}
