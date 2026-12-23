import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/l10n/app_localizations.dart';
import 'package:kalori_takip/l10n/app_localizations_en.dart';
import 'package:kalori_takip/providers/auto_backup_provider.dart';
import 'package:kalori_takip/providers/draft_provider.dart';
import 'package:kalori_takip/providers/food_library_provider.dart';
import 'package:kalori_takip/providers/nutrition_provider.dart';
import 'package:kalori_takip/providers/workout_provider.dart';
import 'package:kalori_takip/screens/dashboard_screen.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:provider/provider.dart';

import 'fake_backup_folder.dart';

/// English strings, matching the locale used by [TestApp.pump].
final en = AppLocalizationsEn();

/// Real providers on top of the SharedPreferences mock, plus a host page that
/// can open the screen under test.
class TestApp {
  TestApp._(
    this.storage,
    this.nutrition,
    this.library,
    this.workout,
    this.drafts,
    this.autoBackup,
  );

  final StorageService storage;
  final NutritionProvider nutrition;
  final FoodLibraryProvider library;
  final WorkoutProvider workout;
  final DraftProvider drafts;
  final AutoBackupProvider autoBackup;

  /// Call `SharedPreferences.setMockInitialValues` before this.
  static Future<TestApp> create({
    DateTime Function() clock = DateTime.now,
    StorageService? storage,
    FakeBackupFolder? folder,
  }) async {
    storage ??= StorageService();
    final app = TestApp._(
      storage,
      NutritionProvider(storage: storage, clock: clock),
      FoodLibraryProvider(storage: storage),
      WorkoutProvider(storage: storage, clock: clock),
      DraftProvider(storage: storage, clock: clock),
      AutoBackupProvider(
        storage: storage,
        folder: folder ?? FakeBackupFolder(),
        clock: clock,
      ),
    );
    await app.nutrition.init();
    await app.library.init();
    await app.workout.init();
    await app.drafts.init(nutrition: app.nutrition, library: app.library);
    app.autoBackup.init();
    return app;
  }

  /// Pumps a host page and pushes [screen] on top of it, so the screen can pop
  /// itself after saving.
  Future<void> open(WidgetTester tester, Widget screen) async {
    await pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => screen),
          ),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  /// Opens Today. Its streak banner never stops moving, so tests on it use
  /// [settle] and [tapOn] instead of `pumpAndSettle`.
  Future<void> openDashboard(WidgetTester tester) async {
    await pump(tester, const SizedBox());
    Navigator.of(
      tester.element(find.byType(SizedBox).first),
    ).push(MaterialPageRoute<void>(builder: (_) => const DashboardScreen()));
    await settle(tester);
  }

  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 2400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: nutrition),
          ChangeNotifierProvider.value(value: library),
          ChangeNotifierProvider.value(value: workout),
          ChangeNotifierProvider.value(value: drafts),
          ChangeNotifierProvider.value(value: autoBackup),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: home),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

/// Long enough for a route, a menu and a write to finish.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Scrolls [finder] into view, taps it and waits with [settle].
Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pump();
  await tester.tap(finder);
  await settle(tester);
}

/// The text field whose label is [label].
Finder field(String label) => find.widgetWithText(TextFormField, label);

/// Current text of the field whose label is [label].
String fieldText(WidgetTester tester, String label) =>
    tester.widget<TextFormField>(field(label)).controller!.text;
