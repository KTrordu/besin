import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/form_draft.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/screens/add_edit_meal_screen.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

final _today = DateTime(2026, 12, 24);
final _yesterday = DateTime(2026, 12, 23);

class _TestStorage extends StorageService {
  bool failing = false;
  int dayWrites = 0;

  @override
  Future<bool> writeValue(String key, Object value) async {
    if (failing) return false;
    if (key == 'daily_logs') dayWrites++;
    return super.writeValue(key, value);
  }
}

Meal _meal(String id, {String? name, List<MealItem> items = const []}) => Meal(
  id: id,
  name: name ?? 'Meal $id',
  calories: 300,
  protein: 20,
  carbs: 30,
  fat: 10,
  timestamp: DateTime(2026, 12, 24, 8, 1),
  mealTime: const TimeOfDay(hour: 8, minute: 0),
  mealType: MealType.breakfast,
  quantity: 1.5,
  servingGrams: 40,
  barcode: '111',
  extraNutrients: const {'Fiber': 4},
  items: items,
);

void main() {
  late TestApp app;
  late _TestStorage storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = _TestStorage();
    app = await TestApp.create(
      storage: storage,
      clock: () => DateTime(2026, 12, 24, 10),
    );
  });

  List<Meal> mealsOf(DateTime day) => app.nutrition.dailyLogOf(day).meals;
  List<String> ids(DateTime day) => [for (final m in mealsOf(day)) m.id];

  /// What a restart would load.
  Future<List<String>> storedIds(DateTime day) async => [
    for (final m in (await TestApp.create(
      clock: () => DateTime(2026, 12, 24, 10),
    )).nutrition.dailyLogOf(day).meals)
      m.id,
  ];

  group('moveMeal', () {
    test('writes both days once and keeps the meal as it was', () async {
      await app.nutrition.addMeal(_meal('a'), day: _today);
      storage.dayWrites = 0;
      final moved = await app.nutrition.moveMeal(
        'a',
        from: _today,
        to: _yesterday,
      );
      expect(storage.dayWrites, 1);
      expect(moved!.meal.toJson(), _meal('a').toJson());
      expect(
        [ids(_today), ids(_yesterday)],
        [
          <String>[],
          ['a'],
        ],
      );
      expect(await storedIds(_today), isEmpty);
      expect(await storedIds(_yesterday), ['a']);
    });

    test('a failed write leaves both days alone', () async {
      await app.nutrition.addMeal(_meal('a'), day: _today);
      storage.failing = true;
      await expectLater(
        app.nutrition.moveMeal('a', from: _today, to: _yesterday),
        throwsStateError,
      );
      expect(ids(_today), ['a']);
      expect(ids(_yesterday), isEmpty);
      expect(app.nutrition.allDailyLogs, hasLength(1));
      expect(await storedIds(_today), ['a']);
    });

    test('never overwrites a meal with the same id', () async {
      await app.nutrition.addMeal(_meal('a', name: 'Other'), day: _yesterday);
      await app.nutrition.addMeal(_meal('a'), day: _today);
      final moved = (await app.nutrition.moveMeal(
        'a',
        from: _today,
        to: _yesterday,
      ))!;
      expect(moved.meal.id, isNot('a'));
      expect(
        [for (final m in mealsOf(_yesterday)) m.name],
        ['Other', 'Meal a'],
      );
      final back = await app.nutrition.moveMeal(
        moved.meal.id,
        from: _yesterday,
        to: _today,
        undoing: moved,
      );
      expect(back!.meal.id, 'a');
      expect(mealsOf(_yesterday).single.name, 'Other');
      expect(mealsOf(_today).single.toJson(), _meal('a').toJson());
    });

    test('undoing puts the meal back in its place', () async {
      for (final id in ['a', 'b', 'c']) {
        await app.nutrition.addMeal(_meal(id), day: _today);
      }
      final moved = await app.nutrition.moveMeal(
        'b',
        from: _today,
        to: _yesterday,
      );
      expect(ids(_today), ['a', 'c']);
      await app.nutrition.moveMeal(
        'b',
        from: _yesterday,
        to: _today,
        undoing: moved,
      );
      expect(ids(_today), ['a', 'b', 'c']);
      expect(ids(_yesterday), isEmpty);
    });

    test('to the same day, or of a missing meal, does nothing', () async {
      await app.nutrition.addMeal(_meal('a'), day: _today);
      storage.dayWrites = 0;
      expect(
        await app.nutrition.moveMeal('a', from: _today, to: _today),
        isNull,
      );
      expect(
        await app.nutrition.moveMeal('x', from: _today, to: _yesterday),
        isNull,
      );
      expect(storage.dayWrites, 0);
    });
  });

  // ── From the menu ─────────────────────────────

  Future<void> moveTo(WidgetTester t, DateTime? day) async {
    await tapOn(t, find.byType(PopupMenuButton<String>));
    await t.tap(find.text(en.move));
    await settle(t);
    final picker = t.widget<DatePickerDialog>(find.byType(DatePickerDialog));
    expect(picker.initialDate, app.nutrition.selectedDate);
    Navigator.of(t.element(find.byType(DatePickerDialog))).pop(day);
    await settle(t);
  }

  testWidgets('moving from the menu, and taking it back', (t) async {
    await app.nutrition.addMeal(_meal('a'), day: _today);
    await app.openDashboard(t);
    await moveTo(t, null); // cancelled
    expect(ids(_today), ['a']);
    await moveTo(t, _yesterday);
    expect(
      [ids(_today), ids(_yesterday)],
      [
        <String>[],
        ['a'],
      ],
    );
    expect(
      find.text(en.mealMoved('Meal a', '23 December 2026')),
      findsOneWidget,
    );
    await t.tap(find.text(en.undo));
    await settle(t);
    expect(
      [ids(_today), ids(_yesterday)],
      [
        ['a'],
        <String>[],
      ],
    );
  });

  testWidgets('a failure is reported', (t) async {
    await app.nutrition.addMeal(_meal('a'), day: _today);
    await app.openDashboard(t);
    storage.failing = true;
    await moveTo(t, _yesterday);
    expect(find.text(en.changeNotSaved), findsOneWidget);
    expect(ids(_today), ['a']);
  });

  testWidgets('an unsaved edit goes along, both ways', (t) async {
    await app.nutrition.addMeal(_meal('a'), day: _today);
    await app.open(t, AddEditMealScreen(meal: mealsOf(_today).single));
    await t.enterText(field(en.mealName), 'Edited');
    await t.pump(const Duration(seconds: 1));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    final day = draftKey(DraftKind.meal, day: _today, recordId: 'a');
    final dayBefore = draftKey(DraftKind.meal, day: _yesterday, recordId: 'a');
    expect(app.drafts[day]!.name, 'Edited');

    await t.pumpWidget(const SizedBox());
    await app.openDashboard(t);
    await moveTo(t, _yesterday);
    expect(app.drafts[day], isNull);
    expect(app.drafts[dayBefore]!.name, 'Edited');
    expect(app.drafts.unfinishedMeals(app.nutrition), isEmpty);
    expect(
      (await TestApp.create(
        clock: () => DateTime(2026, 12, 24, 10),
      )).drafts[dayBefore]!.name,
      'Edited',
    );

    await t.tap(find.text(en.undo));
    await settle(t);
    expect(app.drafts[day]!.name, 'Edited');
    expect(app.drafts[dayBefore], isNull);

    // And it still opens in the form, on the other day.
    await moveTo(t, _yesterday);
    app.nutrition.selectDate(_yesterday);
    await t.pumpWidget(const SizedBox());
    await app.open(t, AddEditMealScreen(meal: mealsOf(_yesterday).single));
    expect(fieldText(t, en.mealName), 'Edited');
    await t.ensureVisible(find.text(en.save));
    await t.tap(find.text(en.save));
    await t.pumpAndSettle();
    expect(mealsOf(_yesterday).single.name, 'Edited');
    expect(mealsOf(_today), isEmpty);
  });

  testWidgets('a leftover edit on the other day is not replaced', (t) async {
    SharedPreferences.setMockInitialValues({
      'form_drafts': jsonEncode([
        FormDraft(
          kind: DraftKind.meal,
          day: _yesterday,
          recordId: 'a',
          newId: 'n',
          updatedAt: DateTime(2026, 12, 24, 9),
          state: const {'name': 'Leftover'},
        ).toJson(),
      ]),
    });
    app = await TestApp.create(clock: () => DateTime(2026, 12, 24, 10));
    await app.nutrition.addMeal(_meal('a'), day: _today);
    await app.openDashboard(t);
    await moveTo(t, _yesterday);
    expect(mealsOf(_yesterday).single.id, isNot('a'));
    expect(app.drafts.unfinishedMeals(app.nutrition).single.name, 'Leftover');
  });
}
