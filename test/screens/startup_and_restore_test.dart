import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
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

    Future<void> restore(WidgetTester t, Map<String, dynamic> backup) async {
      FilePicker.platform = _FakePicker(jsonEncode(backup));
      await app.pump(t, const SettingsScreen());
      await t.ensureVisible(find.text(en.restoreJson));
      await t.tap(find.text(en.restoreJson));
      await t.pumpAndSettle();
      // The safety copy is real file I/O, which needs real time.
      await t.runAsync(() async {
        await t.tap(find.text(en.confirm));
        for (var i = 0; i < 20; i++) {
          await t.pump();
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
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
      });
      expect(find.text(en.restoreSuccess), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(app.library.savedFoods.single.name, 'Oats');
    });

    testWidgets('explains that a backup is too new', (t) async {
      await restore(t, {'version': 99});
      expect(find.text(en.restoreTooNew), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(SettingsScreen), findsOneWidget);
    });
  });
}
