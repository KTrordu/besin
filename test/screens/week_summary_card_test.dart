import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/exercise_log.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/widgets/week_summary_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

Meal _meal(String id, double calories) => Meal(
  id: id,
  name: 'Food',
  calories: calories,
  protein: 150,
  carbs: 100,
  fat: 50,
  timestamp: DateTime(2026, 12, 24),
  mealTime: const TimeOfDay(hour: 8, minute: 0),
  mealType: MealType.lunch,
);

void main() {
  late TestApp app;

  // Thursday 24 December 2026; the week starts on the 21st.
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    app = await TestApp.create(clock: () => DateTime(2026, 12, 24, 10));
    final n = app.nutrition;
    await n.addMeal(_meal('a', 2000), day: DateTime(2026, 12, 21));
    await n.addMeal(_meal('b', 1000), day: DateTime(2026, 12, 22));
    await n.addMeal(_meal('c', 9000), day: DateTime(2026, 12, 24)); // today
    await n.addMeal(_meal('d', 1900), day: DateTime(2026, 12, 15));
    n.selectDate(DateTime(2026, 12, 21));
    await n.addWater(1500);
    await n.saveWeight(80, day: DateTime(2026, 12, 18));
    await n.saveWeight(79.5, day: DateTime(2026, 12, 23));
  });

  /// The two values next to [label].
  List<String?> values(WidgetTester t, String label) {
    final row = find.ancestor(of: find.text(label), matching: find.byType(Row));
    final texts = t.widgetList<Text>(
      find.descendant(of: row.first, matching: find.byType(Text)),
    );
    return [for (final text in texts.skip(1)) text.data];
  }

  Future<void> pump(WidgetTester t) =>
      app.pump(t, const SingleChildScrollView(child: WeekSummaryCard()));

  testWidgets('shows this week next to the last one', (t) async {
    await pump(t);
    expect(find.text(en.thisWeek), findsOneWidget);
    expect(find.text('Dec 21 – Dec 27'), findsOneWidget);
    expect(values(t, en.avgDailyCalories), ['1500 kcal', '1900 kcal']);
    expect(values(t, en.avgDailyProtein), ['150 g', '150 g']);
    expect(values(t, en.weekAvgWater), ['1500 ml', '–']);
    expect(values(t, en.weekWeightChange), ['-0.5 kg', '–']);
    expect(values(t, en.weekAveragedDays), ['2 days', '1 days']);
    // 2000 kcal on Monday and today; 1000 kcal is below the threshold.
    expect(values(t, en.daysMetGoal), ['2 days', '1 days']);
    expect(find.text(en.weekSummaryNote), findsOneWidget);
  });

  testWidgets('goes back as far as there are records', (t) async {
    await pump(t);
    final later = find.widgetWithIcon(IconButton, Icons.chevron_right);
    final earlier = find.widgetWithIcon(IconButton, Icons.chevron_left);
    expect(t.widget<IconButton>(later).onPressed, isNull);
    expect(t.widget<IconButton>(earlier).onPressed, isNull);

    await app.nutrition.addMeal(_meal('e', 1700), day: DateTime(2026, 12, 9));
    await t.pumpAndSettle();
    await t.tap(earlier);
    await t.pumpAndSettle();
    expect(values(t, en.avgDailyCalories), ['1900 kcal', '1700 kcal']);
    expect(find.text(en.thisWeek), findsNothing);
    expect(find.text('Dec 14 – Dec 20'), findsWidgets);
    expect(t.widget<IconButton>(earlier).onPressed, isNull);

    await t.tap(later);
    await t.pumpAndSettle();
    expect(find.text(en.thisWeek), findsOneWidget);
  });

  testWidgets('what is not tracked is not shown', (t) async {
    await app.workout.addEntry(
      ExerciseEntry(
        id: 'x',
        name: 'Squat',
        sets: const [ExerciseSet(reps: 5, weightKg: 100)],
        timestamp: DateTime(2026, 12, 24),
      ),
    );
    await pump(t);
    expect(values(t, en.weekWorkoutDays), ['1 days', '0 days']);
    await app.nutrition.setEnableWorkoutTracking(false);
    await app.nutrition.setTrackCarbs(false);
    await t.pumpAndSettle();
    expect(find.text(en.weekWorkoutDays), findsNothing);
    expect(find.text(en.avgDailyCarbs), findsNothing);
    expect(find.text(en.avgDailyProtein), findsOneWidget);
  });

  testWidgets('fits a small phone with a large font', (t) async {
    await pump(t);
    t.view.physicalSize = const Size(320, 568);
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
