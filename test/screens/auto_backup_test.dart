import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/main.dart';
import 'package:kalori_takip/models/auto_backup_state.dart';
import 'package:kalori_takip/screens/settings_screen.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:kalori_takip/widgets/auto_backup_section.dart';
import 'package:provider/provider.dart';
import 'package:kalori_takip/utils/auto_backup_files.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_backup_folder.dart';
import '../helpers/test_app.dart';

/// Encodes without an isolate, which would need real time.
class _Storage extends StorageService {
  final shared = <String>[];

  @override
  Future<EncodedBackup> encodeBackup() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService.encodeStoredValues({
      for (final key in prefs.getKeys()) key: prefs.get(key),
    });
  }

  @override
  Future<void> shareBackupFile(String name, Uint8List bytes) async =>
      shared.add(name);
}

void main() {
  late DateTime now;
  late FakeBackupFolder folder;
  late _Storage storage;
  late TestApp app;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    now = DateTime(2026, 12, 24, 10);
    folder = FakeBackupFolder();
    storage = _Storage();
    app = await TestApp.create(
      clock: () => now,
      storage: storage,
      folder: folder,
    );
    await app.nutrition.addOrUpdateWeight(70);
  });

  Finder toggle() => find.widgetWithText(SwitchListTile, en.autoBackup);

  Future<void> tap(WidgetTester t, Finder finder) async {
    await t.ensureVisible(finder);
    await t.pumpAndSettle();
    await t.tap(finder);
    await t.pumpAndSettle();
  }

  Future<void> openApp(WidgetTester t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(800, 2400);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MultiProvider(
        providers: [
          Provider<StorageService>.value(value: storage),
          ChangeNotifierProvider.value(value: app.nutrition),
          ChangeNotifierProvider.value(value: app.library),
          ChangeNotifierProvider.value(value: app.workout),
          ChangeNotifierProvider.value(value: app.drafts),
          ChangeNotifierProvider.value(value: app.autoBackup),
        ],
        child: const KaloriTakipApp(),
      ),
    );
    await t.pump();
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('turning it on explains the folder, then backs up', (t) async {
    await app.pump(t, const SettingsScreen());
    expect(find.text(en.backUpNow), findsNothing);
    await tap(t, toggle());
    expect(find.text(en.chooseBackupFolderHint), findsOneWidget);
    await tap(t, find.text(en.cancel));
    expect(app.autoBackup.isOn, isFalse);

    await tap(t, toggle());
    await tap(t, find.widgetWithText(FilledButton, en.chooseBackupFolder));
    expect(app.autoBackup.isOn, isTrue);
    expect(find.text('Besin'), findsOneWidget);
    expect(find.text('December 24, 2026 10:00'), findsOneWidget);
    expect(find.text(en.autoBackupDone), findsOneWidget);
    expect(find.text(en.shareLastBackupHint), findsOneWidget);

    await t.pump(const Duration(seconds: 10)); // the message covers the card
    await t.pumpAndSettle();
    await tap(t, find.text(en.shareLastBackup));
    expect(storage.shared, folder.names.toList());

    now = now.add(const Duration(minutes: 5));
    await tap(t, find.text(en.backUpNow));
    // The newer one takes the place of the other from the same day.
    expect(folder.names, {autoBackupName(now)});

    await tap(t, toggle());
    expect(app.autoBackup.isOn, isFalse);
    expect(find.text(en.backUpNow), findsNothing);
  });

  testWidgets('every problem is explained and the folder can be chosen '
      'again', (t) async {
    await app.autoBackup.chooseFolder();
    await app.pump(t, const SettingsScreen());
    for (final (problem, text) in [
      (BackupProblem.permissionLost, en.backupPermissionLost),
      (BackupProblem.noSpace, en.backupNoSpace),
      (BackupProblem.folderMissing, en.backupFolderMissing),
    ]) {
      folder.problem = problem;
      await tap(t, find.text(en.backUpNow));
      expect(find.text(en.autoBackupFailed), findsOneWidget);
      expect(find.text(text), findsWidgets);
      await tap(t, find.text(en.shareLastBackup));
      expect(t.takeException(), isNull);
      await t.pump(const Duration(seconds: 10)); // the messages
      await t.pumpAndSettle();
    }
    folder.problem = null;
    now = now.add(const Duration(minutes: 5));
    await tap(t, find.text(en.chooseBackupFolderAgain));
    await tap(t, find.widgetWithText(FilledButton, en.chooseBackupFolder));
    expect(find.text(en.autoBackupFailed), findsNothing);
  });

  testWidgets('the section exists only on Android', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await app.pump(t, const SettingsScreen());
    expect(find.text(en.autoBackup), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('the card fits a small phone with a large font', (t) async {
    folder.problem = BackupProblem.permissionLost;
    await app.autoBackup.chooseFolder();
    await app.pump(t, const SingleChildScrollView(child: AutoBackupSection()));
    t.view.physicalSize = const Size(320, 568);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpAndSettle();
    await t.ensureVisible(find.text(en.shareLastBackup));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('opening and returning to the app back up when due', (t) async {
    await app.autoBackup.chooseFolder();
    now = now.add(const Duration(days: 1));
    await openApp(t);
    expect(folder.files, hasLength(2));

    now = now.add(const Duration(days: 1));
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(state);
    }
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(folder.files, hasLength(3));
  });

  testWidgets('Today warns after 3 days and can be closed', (t) async {
    await app.autoBackup.chooseFolder();
    folder.problem = BackupProblem.folderMissing;
    now = now.add(const Duration(days: 3));
    await openApp(t);
    expect(find.text(en.autoBackupWarning), findsOneWidget);
    await t.tap(find.byIcon(Icons.close));
    await t.pump();
    expect(find.text(en.autoBackupWarning), findsNothing);
  });
}
