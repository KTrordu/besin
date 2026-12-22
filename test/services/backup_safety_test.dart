import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/daily_log.dart';
import 'package:kalori_takip/models/exercise_log.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/recipe.dart';
import 'package:kalori_takip/models/saved_food.dart';
import 'package:kalori_takip/providers/restore_backup.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

/// Lets a test make the write of one key fail, once.
class _FlakyStorage extends StorageService {
  _FlakyStorage({super.documentsDirectory});

  String? failOnceFor;

  @override
  Future<bool> writeValue(String key, Object value) {
    if (key == failOnceFor) {
      failOnceFor = null;
      return Future.value(false);
    }
    return super.writeValue(key, value);
  }
}

Meal _meal(String name) => Meal(
  id: 'm_$name',
  name: name,
  calories: 100,
  protein: 5,
  carbs: 10,
  fat: 3,
  timestamp: DateTime(2026, 6, 1, 12),
  mealType: MealType.lunch,
);

SavedFood _food(String name) => SavedFood(
  id: 'f_$name',
  name: name,
  calories: 50,
  protein: 1,
  carbs: 2,
  fat: 3,
  createdAt: DateTime(2026),
);

ExerciseEntry _exercise(String name) => ExerciseEntry(
  id: 'e_$name',
  name: name,
  sets: const [ExerciseSet(reps: 8, weightKg: 60)],
  timestamp: DateTime(2026, 6, 1, 18),
);

final _day = DateTime(2026, 6, 1);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory documents;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    documents = Directory.systemTemp.createTempSync('besin_test');
  });
  tearDown(() => documents.deleteSync(recursive: true));

  _FlakyStorage newStorage() =>
      _FlakyStorage(documentsDirectory: () async => documents);

  Future<Map<String, Object?>> storedValues() async {
    final prefs = await SharedPreferences.getInstance();
    return {for (final key in prefs.getKeys()) key: prefs.get(key)};
  }

  /// A phone with one meal, food, recipe and exercise, all called [name].
  Future<TestApp> phoneWith(String name, {StorageService? storage}) async {
    SharedPreferences.setMockInitialValues({});
    final app = await TestApp.create(storage: storage ?? newStorage());
    await app.nutrition.addMeal(_meal(name), day: _day);
    await app.library.addSavedFood(_food(name));
    await app.library.addRecipe(
      Recipe(id: 'r_$name', name: name, ingredients: const [], createdAt: _day),
    );
    await app.workout.addEntry(_exercise(name), day: _day);
    return app;
  }

  Future<String> backupOf(String name) async =>
      jsonEncode((await phoneWith(name)).storage.buildBackupMap());

  Future<void> restore(TestApp app, String json) => restoreBackup(
    json,
    nutrition: app.nutrition,
    library: app.library,
    workout: app.workout,
  );

  // ── B-01: restoring ───────────────────────────

  group('restoreBackup', () {
    test(
      'reloads all providers, so later saves keep the restored data',
      () async {
        final backup = await backupOf('old');
        final app = await phoneWith('current');
        await restore(app, backup);

        expect(app.nutrition.allDailyLogs.single.meals.single.name, 'old');
        expect(app.library.savedFoods.single.name, 'old');
        expect(app.library.recipes.single.name, 'old');
        expect(app.workout.entriesFor(_day).single.name, 'old');

        await app.library.addSavedFood(_food('new'));
        await app.workout.addEntry(_exercise('new'), day: _day);
        final foods = await app.storage.loadSavedFoods();
        final exercises = await app.storage.loadExerciseLogs();
        expect(foods.map((f) => f.name), ['old', 'new']);
        expect(exercises['2026-06-01']!.map((e) => e.name), ['old', 'new']);
      },
    );

    test('copies the current data to the documents folder first', () async {
      final backup = await backupOf('old');
      final app = await phoneWith('current');
      await restore(app, backup);

      final copy = documents.listSync().single as File;
      final json = copy.readAsStringSync();
      expect(jsonDecode(json)['savedFoods'][0]['name'], 'current');

      // The copy is itself a backup that can be restored.
      await restore(app, json);
      expect(app.library.savedFoods.single.name, 'current');
    });

    final damage = <String, void Function(Map<String, dynamic>)>{
      'a damaged day': (b) => b['dailyLogs']['2026-06-01'] = {'date': 5},
      'an unknown meal type': (b) =>
          b['dailyLogs']['2026-06-01']['meals'][0]['mealType'] = 99,
      'a damaged food': (b) => b['savedFoods'][0]['calories'] = 'many',
      'a damaged recipe': (b) => b['recipes'][0].remove('id'),
      'a damaged exercise': (b) => b['exerciseLogs']['2026-06-01'][0] = 1,
      'an invalid exercise day': (b) =>
          b['exerciseLogs']['someday'] = b['exerciseLogs']['2026-06-01'],
      'a section of the wrong type': (b) => b['savedFoods'] = 'x',
      'an empty section': (b) => b['weightLogs'] = null,
      'a setting of the wrong type': (b) => b['trackFat'] = 'yes',
      'an impossible threshold': (b) => b['streakThreshold'] = 7,
    };
    for (final MapEntry(key: name, value: apply) in damage.entries) {
      test('rejects a backup with $name and changes nothing', () async {
        final backup =
            jsonDecode(await backupOf('old')) as Map<String, dynamic>;
        apply(backup);
        final app = await phoneWith('current');
        final before = await storedValues();

        await expectLater(
          restore(app, jsonEncode(backup)),
          throwsFormatException,
        );
        expect(await storedValues(), before);
        expect(app.library.savedFoods.single.name, 'current');
        expect(documents.listSync(), isEmpty);
      });
    }

    test('rejects a backup from a newer app version', () async {
      final backup = jsonDecode(await backupOf('old')) as Map<String, dynamic>;
      backup['version'] = 3;
      final app = await phoneWith('current');
      final before = await storedValues();
      await expectLater(
        restore(app, jsonEncode(backup)),
        throwsA(isA<BackupTooNewException>()),
      );
      expect(await storedValues(), before);
    });

    test('changes nothing when the safety copy cannot be written', () async {
      final backup = await backupOf('old');
      final app = await phoneWith(
        'current',
        storage: _FlakyStorage(
          documentsDirectory: () async =>
              Directory('${documents.path}/does/not/exist'),
        ),
      );
      final before = await storedValues();
      await expectLater(
        restore(app, backup),
        throwsA(isA<FileSystemException>()),
      );
      expect(await storedValues(), before);
    });

    for (final key in ['daily_logs', 'recipes', 'streak_threshold']) {
      test('puts everything back when writing $key fails', () async {
        final backup = await backupOf('old');
        final storage = newStorage();
        final app = await phoneWith('current', storage: storage);
        final before = await storedValues();
        storage.failOnceFor = key;
        await expectLater(restore(app, backup), throwsStateError);
        expect(await storedValues(), before);
        expect(app.library.savedFoods.single.name, 'current');
      });
    }

    test(
      'a version 1 backup restores its favorites into the library',
      () async {
        final app = await phoneWith('current');
        await restore(
          app,
          jsonEncode({
            'version': 1,
            'favoriteMeals': [_meal('Menemen').toJson()],
          }),
        );
        expect(app.library.savedFoods.map((f) => f.name), [
          'current',
          'Menemen',
        ]);
      },
    );
  });

  // ── B-02: damaged records ─────────────────────

  group('a damaged record', () {
    const badDay = {'date': '2026-06-02T00:00:00.000', 'meals': 'broken'};
    const badFood = {'id': 'bad', 'name': 'Bad food', 'calories': null};

    Future<void> damagePhone() async {
      await phoneWith('ok');
      final prefs = await SharedPreferences.getInstance();
      Future<void> change(String key, void Function(dynamic) edit) async {
        final json = jsonDecode(prefs.getString(key)!);
        edit(json);
        await prefs.setString(key, jsonEncode(json));
      }

      await change('daily_logs', (j) => j['2026-06-02'] = badDay);
      await change('saved_foods', (j) => j.insert(0, badFood));
      await change('recipes', (j) => j.add('not a recipe'));
      await change('exercise_logs', (j) => j['2026-06-01'].add({'id': 3}));
    }

    Future<List<dynamic>> kept() async =>
        ((await SharedPreferences.getInstance()).getStringList(
                  'corrupt_records',
                ) ??
                const [])
            .map(jsonDecode)
            .toList();

    test('does not keep the others from loading', () async {
      await damagePhone();
      final app = await TestApp.create(storage: newStorage());
      expect(app.nutrition.allDailyLogs.single.meals.single.name, 'ok');
      expect(app.library.savedFoods.single.name, 'ok');
      expect(app.library.recipes.single.name, 'ok');
      expect(app.workout.entriesFor(_day).single.name, 'ok');
      expect(app.storage.takeNewlyDamagedCount(), 4);
    });

    test('is still there, unchanged, after later saves', () async {
      await damagePhone();
      final app = await TestApp.create(storage: newStorage());
      await app.nutrition.addMeal(_meal('new'), day: DateTime(2026, 6, 2));
      await app.library.addSavedFood(_food('new'));

      final records = await kept();
      expect(records, hasLength(4));
      expect(
        records,
        containsAll([
          {'key': 'daily_logs', 'id': '2026-06-02', 'raw': badDay},
          {'key': 'saved_foods', 'id': '0', 'raw': badFood},
        ]),
      );
      final logs = await app.storage.loadDailyLogs();
      expect(logs.keys, ['2026-06-01', '2026-06-02']);
    });

    test('is reported and stored only once', () async {
      await damagePhone();
      final first = await TestApp.create(storage: newStorage());
      expect(first.storage.takeNewlyDamagedCount(), 4);
      expect(first.storage.takeNewlyDamagedCount(), 0);
      final second = await TestApp.create(storage: newStorage());
      expect(second.storage.takeNewlyDamagedCount(), 0);
      expect(await kept(), hasLength(4));
    });

    test('blocks startup when its raw form cannot be kept', () async {
      await damagePhone();
      final before = await storedValues();
      final storage = newStorage()..failOnceFor = 'corrupt_records';
      await expectLater(TestApp.create(storage: storage), throwsStateError);
      expect((await storedValues())['daily_logs'], before['daily_logs']);
    });

    test('travels in the backup without making it unusable', () async {
      await damagePhone();
      final app = await TestApp.create(storage: newStorage());
      final backup = jsonEncode(app.storage.buildBackupMap());

      final other = await phoneWith('other');
      await restore(other, backup);
      expect(other.library.savedFoods.single.name, 'ok');
      expect(await kept(), hasLength(4));
    });

    test('in a single-value key falls back to the default', () async {
      SharedPreferences.setMockInitialValues({
        'default_goals': '{"calories": "x"}',
        'streak_data': 'not json',
      });
      final app = await TestApp.create(storage: newStorage());
      expect(
        app.nutrition.defaultGoals.calories,
        DailyGoals.defaultGoals.calories,
      );
      expect(app.storage.takeNewlyDamagedCount(), 2);
      expect((await kept()).map((r) => r['raw']), [
        {'calories': 'x'},
        'not json',
      ]);
    });
  });

  test(
    'an unreadable collection stops startup and can be exported raw',
    () async {
      SharedPreferences.setMockInitialValues({
        'daily_logs': '{"2026-06-01": {"date"',
        'track_fat': false,
      });
      final storage = newStorage();
      await expectLater(
        TestApp.create(storage: storage),
        throwsFormatException,
      );
      final raw = storage.buildRawDump()['rawPreferences'];
      expect(raw, {'daily_logs': '{"2026-06-01": {"date"', 'track_fat': false});
      expect((await storedValues())['daily_logs'], '{"2026-06-01": {"date"');
    },
  );
}
