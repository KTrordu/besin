import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/l10n/app_localizations_tr.dart';
import 'package:kalori_takip/main.dart';
import 'package:kalori_takip/models/saved_food.dart';
import 'package:kalori_takip/screens/settings_screen.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

class _FakePicker extends FilePicker {
  _FakePicker(this.content);

  final String content;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = true,
    int compressionQuality = 30,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async {
    final bytes = utf8.encode(content);
    return FilePickerResult([
      PlatformFile(name: 'backup.json', size: bytes.length, bytes: bytes),
    ]);
  }
}

void main() {
  testWidgets('the startup error screen follows the phone language', (t) async {
    t.platformDispatcher.localesTestValue = const [Locale('tr')];
    addTearDown(t.platformDispatcher.clearLocalesTestValue);
    final tr = AppLocalizationsTr();
    var exports = 0;
    await t.pumpWidget(InitErrorApp(onExportRawData: () async => exports++));
    await t.pumpAndSettle();
    expect(find.text(tr.initErrorBody), findsOneWidget);
    await t.tap(find.text(tr.exportRawData));
    await t.pumpAndSettle();
    expect(exports, 1);
  });

  testWidgets('a failing raw export is reported', (t) async {
    await t.pumpWidget(
      InitErrorApp(onExportRawData: () async => throw StateError('no disk')),
    );
    await t.pumpAndSettle();
    await t.tap(find.text(en.exportRawData));
    await t.pumpAndSettle();
    expect(find.textContaining('no disk'), findsOneWidget);
  });

  testWidgets('the user is told about damaged records', (t) async {
    SharedPreferences.setMockInitialValues({
      'saved_foods': '[{"id": 1}, {"id": 2}]',
    });
    final app = await TestApp.create();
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
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text(en.damagedRecordsBody(2)), findsOneWidget);
    await t.tap(find.text('OK'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text(en.damagedRecordsBody(2)), findsNothing);
  });

  group('restoring from settings', () {
    late Directory documents;
    late TestApp app;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      documents = Directory.systemTemp.createTempSync('besin_test');
      app = await TestApp.create(
        storage: StorageService(documentsDirectory: () async => documents),
      );
    });
    tearDown(() => documents.deleteSync(recursive: true));

    /// Real file I/O takes as long as the computer needs: waits for [done],
    /// at most 10 seconds, and a little longer for what comes after it.
    Future<void> waitFor(WidgetTester t, bool Function() done) async {
      final watch = Stopwatch()..start();
      for (var after = 0; after < 5;) {
        await t.pump();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        if (done() || watch.elapsed > const Duration(seconds: 10)) after++;
      }
    }

    bool shows(Finder finder, [int count = 1]) =>
        finder.evaluate().length == count;

    Future<void> restore(
      WidgetTester t,
      Map<String, dynamic> backup,
      String message,
    ) async {
      bool done() => shows(find.text(message));
      FilePicker.platform = _FakePicker(jsonEncode(backup));
      await app.pump(t, const SettingsScreen());
      await t.ensureVisible(find.text(en.restoreJson));
      await t.tap(find.text(en.restoreJson));
      await t.pumpAndSettle();
      // The safety copy is real file I/O, which needs real time.
      await t.runAsync(() async {
        await t.tap(find.text(en.confirm));
        await waitFor(t, done);
      });
      await t.pump(const Duration(seconds: 1));
    }

    testWidgets('loads the backup into the library', (t) async {
      await restore(t, {
        'version': 2,
        'savedFoods': [
          SavedFood(
            id: 'f',
            name: 'Oats',
            calories: 370,
            protein: 13,
            carbs: 60,
            fat: 7,
            createdAt: DateTime(2026),
          ).toJson(),
        ],
      }, en.restoreSuccess);
      expect(find.text(en.restoreSuccess), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(app.library.savedFoods.single.name, 'Oats');
    });

    testWidgets('explains that a backup is too new', (t) async {
      await restore(t, {'version': 99}, en.restoreTooNew);
      expect(find.text(en.restoreTooNew), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(SettingsScreen), findsOneWidget);
    });

    /// Runs [action], which needs real file I/O, and lets it finish.
    Future<void> withFiles(
      WidgetTester t,
      Future<void> Function() action,
      bool Function() done,
    ) async {
      await t.runAsync(() async {
        await action();
        await waitFor(t, done);
      });
      await t.pump(const Duration(seconds: 1));
    }

    File putCopy(String stamp, String food) =>
        File('${documents.path}/besin_before_restore_$stamp.json')
          ..writeAsStringSync(
            jsonEncode({
              'version': 2,
              'savedFoods': [
                {
                  'id': food,
                  'name': food,
                  'calories': 1,
                  'protein': 1,
                  'carbs': 1,
                  'fat': 1,
                  'createdAt': '2026-01-01T00:00:00.000',
                },
              ],
            }),
          );

    testWidgets('lists the safety copies and restores one of them', (t) async {
      putCopy('20260102_080500', 'Old');
      putCopy('20260103_091500', 'Older');
      await withFiles(
        t,
        () => app.pump(t, const SettingsScreen()),
        () => shows(find.byTooltip(en.restoreCopy), 2),
      );
      expect(find.text('January 3, 2026 09:15'), findsOneWidget);
      final tile = find.widgetWithText(ListTile, 'January 2, 2026 08:05');
      expect(tile, findsOneWidget);

      await t.tap(
        find.descendant(of: tile, matching: find.byTooltip(en.restoreCopy)),
      );
      await t.pumpAndSettle();
      await t.tap(find.text(en.cancel));
      await t.pumpAndSettle();
      expect(app.library.savedFoods, isEmpty);

      await t.tap(
        find.descendant(of: tile, matching: find.byTooltip(en.restoreCopy)),
      );
      await t.pumpAndSettle();
      await withFiles(
        t,
        () => t.tap(find.text(en.confirm)),
        () => shows(find.byTooltip(en.restoreCopy), 3),
      );
      expect(find.text(en.restoreSuccess), findsOneWidget);
      expect(app.library.savedFoods.single.name, 'Old');
      // The copy made just now joined the list.
      expect(find.byTooltip(en.restoreCopy), findsNWidgets(3));
    });

    testWidgets('shares a safety copy', (t) async {
      final file = putCopy('20260102_080500', 'Old');
      final shared = <Object?>[];
      const channel = MethodChannel('dev.fluttercommunity.plus/share');
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        shared.addAll((call.arguments as Map)['paths'] as List);
        return 'ok';
      });
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      await withFiles(
        t,
        () => app.pump(t, const SettingsScreen()),
        () => shows(find.byTooltip(en.shareCopy)),
      );
      await withFiles(
        t,
        () => t.tap(find.byTooltip(en.shareCopy)),
        () => shared.isNotEmpty,
      );
      expect(File(shared.single as String).absolute.uri, file.absolute.uri);
    });

    testWidgets('says so when there are no safety copies', (t) async {
      await withFiles(
        t,
        () => app.pump(t, const SettingsScreen()),
        () => shows(find.text(en.noSafetyCopies)),
      );
      expect(find.text(en.noSafetyCopies), findsOneWidget);
    });
  });
}
