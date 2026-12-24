import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/auto_backup_state.dart';
import 'package:kalori_takip/providers/auto_backup_provider.dart';
import 'package:kalori_takip/providers/restore_backup.dart';
import 'package:kalori_takip/services/backup_folder.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:kalori_takip/utils/auto_backup_files.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_backup_folder.dart';
import '../helpers/test_app.dart';

class _Storage extends StorageService {
  _Storage({super.documentsDirectory});

  final shared = <String, Uint8List>{};

  /// Runs before each write of a key.
  Future<void> Function(String key)? onWrite;
  String? failingKey;

  @override
  Future<bool> writeValue(String key, Object value) async {
    await onWrite?.call(key);
    if (key == failingKey) return false;
    return super.writeValue(key, value);
  }

  @override
  Future<void> shareBackupFile(String name, Uint8List bytes) async =>
      shared[name] = bytes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DateTime now;
  late FakeBackupFolder folder;
  late _Storage storage;
  late Directory documents;
  late TestApp app;

  Future<void> start() async {
    storage = _Storage(documentsDirectory: () async => documents);
    app = await TestApp.create(
      clock: () => now,
      storage: storage,
      folder: folder,
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    now = DateTime(2026, 12, 24, 10);
    folder = FakeBackupFolder();
    documents = Directory.systemTemp.createTempSync('besin_test');
    await start();
  });
  tearDown(() => documents.deleteSync(recursive: true));

  AutoBackupProvider backup() => app.autoBackup;

  /// Records one weight and turns the backup on, which makes the first one.
  Future<void> turnOn() async {
    await app.nutrition.addOrUpdateWeight(70);
    expect(await backup().chooseFolder(), AutoBackupResult.done);
  }

  group('when', () {
    test('it is off until a folder is chosen', () async {
      await app.nutrition.addOrUpdateWeight(70);
      await backup().backUpIfDue();
      expect(backup().isOn, isFalse);
      expect(folder.files, isEmpty);

      folder.nextPick = null;
      expect(await backup().chooseFolder(), isNull);
      expect(backup().isOn, isFalse);
    });

    test('a new backup is made only after 24 hours', () async {
      await turnOn();
      expect(folder.names, {autoBackupName(now)});
      now = now.add(const Duration(hours: 23, minutes: 59));
      await backup().backUpIfDue();
      expect(folder.files, hasLength(1));
      now = now.add(const Duration(minutes: 1));
      await backup().backUpIfDue();
      expect(folder.files, hasLength(2));
      expect(backup().lastSuccess, now);
    });

    test('the 24 hours go on counting after a restart', () async {
      await turnOn();
      now = now.add(const Duration(hours: 1));
      await start();
      expect(backup().isOn, isTrue);
      expect(backup().folderName, 'Besin');
      await backup().backUpIfDue();
      expect(folder.files, hasLength(1));
    });

    test('a clock that was set back does not stop the backups', () async {
      now = DateTime(2030);
      await turnOn();
      now = DateTime(2026, 12, 24);
      await backup().backUpIfDue();
      expect(folder.names, contains(autoBackupName(now)));
      expect(backup().lastSuccess, now);
      await backup().backUpIfDue();
      expect(folder.files, hasLength(2));
    });

    test('two backups never run at once', () async {
      await turnOn();
      now = now.add(const Duration(days: 2));
      folder.gate = Completer();
      folder.writes = 0;
      final first = backup().backUpNow();
      final second = backup().backUpNow();
      unawaited(backup().backUpIfDue());
      expect(backup().isRunning, isTrue);
      folder.gate!.complete();
      expect(await first, AutoBackupResult.done);
      expect(await second, AutoBackupResult.done);
      expect(folder.writes, 1);
      expect(backup().isRunning, isFalse);
    });

    test('two backups in the same second get different names', () async {
      await turnOn();
      final first = autoBackupName(now);
      expect(folder.names, {first});
      expect(await backup().backUpNow(), AutoBackupResult.done);
      // Written next to the first one, which only then makes room for it.
      expect(folder.names, {
        autoBackupName(now.add(const Duration(seconds: 1))),
      });
      expect(folder.deleted, [first]);
    });

    test('elsewhere than on Android it does nothing', () async {
      await turnOn();
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      now = now.add(const Duration(days: 2));
      await backup().backUpIfDue();
      expect(backup().isSupported, isFalse);
      expect(folder.files, hasLength(1));
    });
  });

  group('without records', () {
    test('a new installation leaves the old backups alone', () async {
      for (var day = 1; day <= 9; day++) {
        folder.put(autoBackupName(DateTime(2026, 11, day)));
      }
      final before = folder.names;
      expect(await backup().chooseFolder(), AutoBackupResult.noRecords);
      await backup().backUpIfDue();
      expect(await backup().backUpNow(), AutoBackupResult.noRecords);
      expect(folder.names, before);
      expect(backup().problem, isNull);

      await app.nutrition.addWater(250);
      await backup().backUpIfDue();
      expect(folder.names, contains(autoBackupName(now)));
    });

    test('goals and an emptied day are not records', () async {
      await app.nutrition.updateDefaultGoals(app.nutrition.defaultGoals);
      await app.nutrition.addWater(250);
      await app.nutrition.addWater(-250);
      expect(await backup().chooseFolder(), AutoBackupResult.noRecords);
    });

    test('unreadable data is never written over good backups', () async {
      await turnOn();
      final before = folder.names;
      SharedPreferences.setMockInitialValues({
        'daily_logs': '{broken',
        'auto_backup': (await SharedPreferences.getInstance()).getString(
          'auto_backup',
        )!,
      });
      await storage.ensureInitialized();
      now = now.add(const Duration(days: 2));
      expect(await backup().backUpNow(), AutoBackupResult.failed);
      expect(folder.names, before);
    });
  });

  group('writing', () {
    test('a file cut short counts as a failure and is removed', () async {
      await turnOn();
      final good = folder.names;
      final last = backup().lastSuccess;
      now = now.add(const Duration(days: 1));
      folder.truncates = true;
      expect(await backup().backUpNow(), AutoBackupResult.failed);
      expect(backup().problem, BackupProblem.notVerified);
      expect(backup().lastSuccess, last);
      expect(folder.names, good);

      folder.truncates = false;
      await backup().backUpIfDue();
      expect(backup().problem, isNull);
    });

    test('a full phone keeps every old backup', () async {
      for (var day = 1; day <= 12; day++) {
        folder.put(autoBackupName(DateTime(2026, 12, day)));
      }
      final before = folder.names;
      folder.writeProblem = BackupProblem.noSpace;
      await app.nutrition.addOrUpdateWeight(70);
      expect(await backup().chooseFolder(), AutoBackupResult.failed);
      expect(backup().problem, BackupProblem.noSpace);
      expect(folder.names, before);
    });

    test('a half-written file left by a crash does not replace a good '
        'one', () async {
      await turnOn();
      final good = folder.names.single;
      // Stays behind, as when the app is closed while writing.
      now = now.add(const Duration(days: 1));
      final half = autoBackupName(now);
      folder
        ..truncates = true
        ..failsToDelete = true;
      await backup().backUpNow();
      expect(folder.names, {good, half});

      await start();
      folder
        ..truncates = false
        ..failsToDelete = false;
      await backup().shareLast();
      expect(storage.shared.keys, [good]);
      now = now.add(const Duration(hours: 1));
      await backup().backUpIfDue();
      expect(folder.names, {good, autoBackupName(now)});
    });
  });

  group('old backups', () {
    test('go only when a new one is verified, foreign files never', () async {
      final foreign = {
        'notes.txt',
        'besin_backup_20200101_1200.json',
        'besin_auto_20200101_120000 (1).json',
        'besin_auto_20209901_120000.json',
      };
      foreign.forEach(folder.put);
      for (var day = 1; day <= 12; day++) {
        folder.put(autoBackupName(DateTime(2026, 12, day)));
      }
      await turnOn();
      expect(folder.names, {
        ...foreign,
        autoBackupName(now),
        for (var day = 7; day <= 12; day++)
          autoBackupName(DateTime(2026, 12, day)),
      });
      expect(folder.deleted, hasLength(6));
    });

    test('that cannot be deleted do not fail the new backup', () async {
      for (var day = 1; day <= 12; day++) {
        folder.put(autoBackupName(DateTime(2026, 12, day)));
      }
      folder.failsToDelete = true;
      await turnOn();
      expect(folder.files, hasLength(13));
    });
  });

  group('a lost folder', () {
    test('is reported and works again once chosen again', () async {
      await turnOn();
      final last = backup().lastSuccess;
      now = now.add(const Duration(days: 1));
      folder.problem = BackupProblem.permissionLost;
      await backup().backUpIfDue();
      expect(backup().problem, BackupProblem.permissionLost);
      expect(backup().lastSuccess, last);
      expect(backup().isOn, isTrue);

      await start();
      expect(backup().problem, BackupProblem.permissionLost);
      folder.problem = null;
      expect(await backup().chooseFolder(), AutoBackupResult.done);
      expect(backup().problem, isNull);
      expect(folder.files, hasLength(2));
      expect(folder.released, isEmpty);
    });

    test('is given up for the new one', () async {
      await turnOn();
      folder
        ..files.clear()
        ..nextPick = (uri: 'other', name: 'Other');
      now = now.add(const Duration(hours: 1));
      expect(await backup().chooseFolder(), AutoBackupResult.done);
      expect(folder.released, ['folder']);
      expect(backup().folderName, 'Other');
      expect(folder.names, {autoBackupName(now)});
    });

    test('warns after 3 days, and again 3 days after closing', () async {
      await turnOn();
      folder.problem = BackupProblem.folderMissing;
      now = now.add(const Duration(days: 2, hours: 23));
      await backup().backUpIfDue();
      expect(backup().showsWarning, isFalse);
      now = now.add(const Duration(hours: 1));
      expect(backup().showsWarning, isTrue);
      await backup().closeWarning();
      expect(backup().showsWarning, isFalse);
      now = now.add(const Duration(days: 3));
      expect(backup().showsWarning, isTrue);
      folder.problem = null;
      await backup().backUpIfDue();
      expect(backup().showsWarning, isFalse);
    });

    test('days without opening the app are no reason to warn', () async {
      await turnOn();
      now = now.add(const Duration(days: 10));
      expect(backup().showsWarning, isFalse);
    });

    test('warns although the clock was set back', () async {
      now = DateTime(2030);
      await turnOn();
      folder.problem = BackupProblem.folderMissing;
      now = DateTime(2026, 12, 24);
      await backup().backUpIfDue();
      expect(backup().showsWarning, isFalse);
      now = now.add(const Duration(days: 3));
      expect(backup().showsWarning, isTrue);
    });

    test('without a folder picker it stays off', () async {
      folder.pickProblem = BackupProblem.noPicker;
      await expectLater(
        backup().chooseFolder(),
        throwsA(isA<BackupFolderException>()),
      );
      expect(backup().isOn, isFalse);
    });
  });

  test('turning it off forgets the folder and keeps the files', () async {
    await turnOn();
    await backup().turnOff();
    expect(backup().isOn, isFalse);
    expect(folder.released, ['folder']);
    expect(folder.files, hasLength(1));
    now = now.add(const Duration(days: 2));
    await backup().backUpIfDue();
    expect(folder.files, hasLength(1));
  });

  group('restoring', () {
    Future<void> restore(String json) => restoreBackup(
      json,
      nutrition: app.nutrition,
      library: app.library,
      workout: app.workout,
    );

    Map<String, dynamic> withoutDate(Map<String, dynamic> map) =>
        {...map}..remove('exportDate');

    test('an automatic backup equals a manual one and restores', () async {
      await app.nutrition.addWater(500);
      await turnOn();
      final json = utf8.decode(folder.files.values.single);
      final map = jsonDecode(json) as Map<String, dynamic>;
      expect(withoutDate(map), withoutDate(storage.buildBackupMap()));
      expect(json, isNot(contains('folder')));

      await app.nutrition.addWater(750);
      await app.nutrition.addOrUpdateWeight(90);
      await restore(json);
      expect(app.nutrition.currentDailyLog.waterIntake, 500);
      expect(app.nutrition.weightLogs.single.weightKg, 70);
    });

    test('leaves the folder and the last result alone', () async {
      await turnOn();
      final prefs = await SharedPreferences.getInstance();
      final before = prefs.getString('auto_backup');
      expect(before, isNotNull);
      await restore(jsonEncode({'version': 2, 'auto_backup': 'x'}));
      expect(prefs.getString('auto_backup'), before);
      await start();
      expect(backup().isOn, isTrue);
    });

    test('no backup starts from half-restored data, and one that ends '
        'meanwhile survives the rollback', () async {
      await turnOn();
      now = now.add(const Duration(days: 2));
      folder.gate = Completer();
      final running = backup().backUpNow();
      AutoBackupResult? ended;
      unawaited(running.then((result) => ended = result));
      final waited = Stopwatch()..start();
      while (folder.writes < 2) {
        if (ended != null || waited.elapsed > const Duration(seconds: 10)) {
          fail(
            'The backup did not start writing: '
            '${ended == null ? 'still running after 10 s' : 'ended as $ended'}'
            ', problem: ${backup().problem}, writes: ${folder.writes}',
          );
        }
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      AutoBackupResult? meanwhile;
      storage
        ..failingKey = 'recipes'
        ..onWrite = (key) async {
          if (key != 'weight_logs') return;
          storage.onWrite = null;
          expect(storage.isRestoring, isTrue);
          folder.gate!.complete();
          expect(await running, AutoBackupResult.done);
          meanwhile = await backup().backUpNow();
        };
      await expectLater(
        restore(
          jsonEncode({'version': 2, 'weightLogs': <Object>[], 'recipes': []}),
        ),
        throwsStateError,
      );
      expect(meanwhile, AutoBackupResult.skipped);
      expect(storage.isRestoring, isFalse);
      expect(folder.files, hasLength(2));
      await start();
      expect(backup().lastSuccess, now);
    });
  });
}
