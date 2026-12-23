import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/saved_food.dart';
import 'package:kalori_takip/providers/restore_backup.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

/// Fails the write of `saved_foods` while [failing] is set.
class _FailingStorage extends StorageService {
  _FailingStorage({super.documentsDirectory});

  bool failing = false;

  @override
  Future<bool> writeValue(String key, Object value) async {
    if (failing && key == 'saved_foods') {
      failing = false;
      return false;
    }
    return super.writeValue(key, value);
  }
}

SavedFood _food(String name) => SavedFood(
  id: 'f_$name',
  name: name,
  calories: 50,
  protein: 1,
  carbs: 2,
  fat: 3,
  createdAt: DateTime(2026),
);

String _backup(String food) => jsonEncode({
  'version': 2,
  'savedFoods': [_food(food).toJson()],
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory documents;
  late _FailingStorage storage;
  late TestApp app;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    documents = Directory.systemTemp.createTempSync('besin_test');
    storage = _FailingStorage(documentsDirectory: () async => documents);
    app = await TestApp.create(storage: storage);
  });
  tearDown(() => documents.deleteSync(recursive: true));

  void put(String name) =>
      File('${documents.path}/$name').writeAsStringSync(_backup(name));

  Set<String> names() => {
    for (final e in documents.listSync())
      e.uri.pathSegments.lastWhere((s) => s.isNotEmpty),
  };

  Future<void> restore(String json) => restoreBackup(
    json,
    nutrition: app.nutrition,
    library: app.library,
    workout: app.workout,
  );

  const old = [
    'besin_before_restore_20260101_080000.json',
    'besin_before_restore_20260102_080000.json',
    'besin_before_restore_20260103_080000.json',
    'besin_before_restore_20260104_080000.json',
  ];
  const unrelated = [
    'besin_backup_20250101_0800.json',
    'besin_before_restore_notes.json',
    'besin_before_restore_20250101_080000.json.bak',
    'my_besin_before_restore_20250101_080000.json',
    'notes.txt',
  ];

  test('copies are listed newest first, without other files', () async {
    [old[1], old[3], old[0], ...unrelated].forEach(put);
    Directory(
      '${documents.path}/besin_before_restore_20260105_080000.json',
    ).createSync();
    final copies = await storage.listSafetyCopies();
    expect(copies.map((c) => c.createdAt), [
      DateTime(2026, 1, 4, 8),
      DateTime(2026, 1, 2, 8),
      DateTime(2026, 1, 1, 8),
    ]);
  });

  test(
    'a successful restore keeps the newest 3 copies and every other file',
    () async {
      [...old, ...unrelated].forEach(put);
      final before = names();
      await restore(_backup('restored'));

      final created = names().difference(before);
      expect(created, hasLength(1));
      expect(names(), {...unrelated, old[2], old[3], ...created});
      expect(app.library.savedFoods.single.name, 'restored');
    },
  );

  test('the copy just made survives even if the clock went back', () async {
    const future = [
      'besin_before_restore_20990101_080000.json',
      'besin_before_restore_20990102_080000.json',
      'besin_before_restore_20990103_080000.json',
    ];
    future.forEach(put);
    await restore(_backup('restored'));
    expect(names(), hasLength(3));
    expect(names(), isNot(contains(future[0])));
    expect(names(), containsAll(future.skip(1)));
  });

  test('a rejected backup deletes nothing', () async {
    old.forEach(put);
    await expectLater(restore('{"version": 99}'), throwsA(anything));
    await expectLater(restore('{}'), throwsFormatException);
    expect(names(), old.toSet());
  });

  test('a failed restore deletes nothing', () async {
    old.forEach(put);
    storage.failing = true;
    await expectLater(restore(_backup('restored')), throwsStateError);
    expect(names(), containsAll(old));
  });

  test(
    'copies made within the same second do not overwrite each other',
    () async {
      await restore(_backup('a'));
      await restore(_backup('b'));
      await restore(_backup('c'));
      final copies = await storage.listSafetyCopies();
      final foods = [
        for (final c in copies)
          [
            for (final f in jsonDecode(c.file.readAsStringSync())['savedFoods'])
              f['name'],
          ],
      ];
      expect(foods, [
        ['b'],
        ['a'],
        <String>[],
      ]);
    },
  );

  test('restoring a copy brings back exactly the earlier data', () async {
    // Nothing recorded yet: the backup's records must not stay behind.
    final backup = jsonDecode(_backup('a')) as Map<String, dynamic>
      ..['weightLogs'] = [
        {'date': '2026-06-01T00:00:00.000', 'weightKg': 70},
      ]
      ..['customNutrients'] = ['Fiber']
      ..['defaultGoals'] = {'calories': 1, 'protein': 1, 'carbs': 1, 'fat': 1};
    final goals = app.nutrition.defaultGoals.calories;
    await restore(jsonEncode(backup));
    expect(app.nutrition.weightLogs, hasLength(1));

    final copy = (await storage.listSafetyCopies()).single;
    await restore(await copy.file.readAsString());
    expect(app.library.savedFoods, isEmpty);
    expect(app.nutrition.weightLogs, isEmpty);
    expect(app.nutrition.customNutrients, isEmpty);
    expect(app.nutrition.defaultGoals.calories, goals);
  });
}
