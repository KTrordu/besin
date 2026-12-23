import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/main.dart';
import 'package:kalori_takip/models/exercise_log.dart';
import 'package:kalori_takip/screens/dashboard_screen.dart';
import 'package:kalori_takip/screens/settings_screen.dart';
import 'package:kalori_takip/screens/stats_screen.dart';
import 'package:kalori_takip/screens/workout_screen.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

/// The dashboard animates forever, so pumpAndSettle would never return.
Future<void> _settle(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(seconds: 1));
}

void main() {
  late TestApp app;

  Future<void> start(WidgetTester t, {required bool workoutTracking}) async {
    SharedPreferences.setMockInitialValues({
      'enable_workout_tracking': workoutTracking,
    });
    app = await TestApp.create();
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(800, 2400);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MultiProvider(
        providers: [
          Provider<StorageService>.value(value: app.storage),
          ChangeNotifierProvider.value(value: app.nutrition),
          ChangeNotifierProvider.value(value: app.library),
          ChangeNotifierProvider.value(value: app.workout),
          ChangeNotifierProvider.value(value: app.drafts),
          ChangeNotifierProvider.value(value: app.autoBackup),
        ],
        child: const KaloriTakipApp(),
      ),
    );
    await _settle(t);
  }

  Finder tab(String label) => find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  );

  Future<void> open(WidgetTester t, String label) async {
    await t.tap(tab(label));
    await _settle(t);
  }

  testWidgets('the workout tab is hidden while tracking is off', (t) async {
    await start(t, workoutTracking: false);
    expect(tab(en.navWorkout), findsNothing);
    await open(t, en.navStats);
    expect(find.byType(StatsScreen), findsOneWidget);
    await open(t, en.navSettings);
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('turning tracking off in settings stays there and keeps the '
      'records', (t) async {
    await start(t, workoutTracking: true);
    await app.workout.addEntry(
      ExerciseEntry(
        id: 'e',
        name: 'Squat',
        sets: const [ExerciseSet(reps: 5, weightKg: 100)],
        timestamp: DateTime.now(),
      ),
    );
    await open(t, en.navWorkout);
    expect(find.text('Squat'), findsOneWidget);

    await open(t, en.navSettings);
    await t.tap(find.text(en.showWorkoutTracking));
    await _settle(t);
    expect(tab(en.navWorkout), findsNothing);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect((await app.storage.loadExerciseLogs()).values.single, hasLength(1));

    await t.tap(find.text(en.showWorkoutTracking));
    await _settle(t);
    await open(t, en.navWorkout);
    expect(find.text('Squat'), findsOneWidget);
  });

  testWidgets('hiding the open tab goes back to the first one', (t) async {
    await start(t, workoutTracking: true);
    await open(t, en.navWorkout);
    await app.nutrition.setEnableWorkoutTracking(false);
    await _settle(t);
    expect(find.byType(WorkoutScreen), findsNothing);
    expect(find.byType(DashboardScreen), findsOneWidget);

    await app.nutrition.setEnableWorkoutTracking(true);
    await _settle(t);
    expect(find.byType(DashboardScreen), findsOneWidget);
  });
}
