import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/cooked_dish.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/recipe.dart';
import 'package:kalori_takip/models/vessel.dart';
import 'package:kalori_takip/providers/restore_backup.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/phone_prefs.dart';
import '../helpers/test_app.dart';

final _now = DateTime(2026, 6, 2, 12);
final _today = DateTime(2026, 6, 2);
final _yesterday = DateTime(2026, 6, 1);

/// 1200 kcal.
CookedDish _dish({DishWeight? weight = (grams: 2400, part: 1)}) => CookedDish(
  id: 'd',
  name: 'Stew',
  ingredients: const [
    RecipeIngredient(
      id: 'i1',
      name: 'Meat',
      calories: 400,
      protein: 40,
      carbs: 0,
      fat: 20,
      quantity: 2,
      servingGrams: 100,
    ),
    RecipeIngredient(
      id: 'i2',
      name: 'Beans',
      calories: 400,
      protein: 20,
      carbs: 60,
      fat: 2,
      extraNutrients: {'Fiber': 16},
    ),
  ],
  cookedAt: _now,
  weight: weight,
  bowls: 6,
);

Meal _eat(String id, CookedDish dish, double part) => Meal.fromItems(
  id: id,
  name: dish.name,
  items: dish.itemsOf(part, idPrefix: id),
  timestamp: _now,
  mealType: MealType.lunch,
  cooked: (dishId: dish.id, part: part),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory documents;
  late PhonePrefs prefs;
  late TestApp app;

  Future<TestApp> create() => TestApp.create(
    clock: () => _now,
    storage: StorageService(documentsDirectory: () async => documents),
  );

  setUp(() async {
    prefs = PhonePrefs.install();
    documents = Directory.systemTemp.createTempSync('besin_dishes');
    app = await create();
    await app.library.addDish(_dish());
  });
  tearDown(() => documents.deleteSync(recursive: true));

  double left() => app.nutrition.partLeftOf('d');
  Matcher near(double value) => closeTo(value, 1e-6);

  Future<void> restore(Map<String, dynamic> backup) => restoreBackup(
    jsonEncode(backup),
    nutrition: app.nutrition,
    library: app.library,
    workout: app.workout,
  );

  test('grams follow the last weighing, calories do not change', () async {
    var dish = app.library.dishById('d')!;
    final first = _eat('a', dish, dish.partOfGrams(300)!);
    await app.nutrition.addMeal(first);
    expect(first.calories, near(150));
    expect(first.extraNutrients['Fiber'], near(2));
    expect(dish.totalCalories * left(), near(1050));
    expect(dish.gramsOf(left()), near(2100));

    await app.library.updateDish(
      'd',
      (d) => d.withWeight((grams: 2000, part: left())),
    );
    dish = app.library.dishById('d')!;
    expect(dish.totalCalories * left(), near(1050));
    expect(dish.gramsOf(left()), near(2000));

    final second = _eat('b', dish, dish.partOfGrams(200)!);
    await app.nutrition.addMeal(second);
    expect(second.calories, near(105));
    expect(dish.totalCalories * left(), near(945));
    expect(dish.gramsOf(left()), near(1800));
    expect(app.nutrition.currentDailyLog.meals.first.calories, near(150));
  });

  test('deleting a meal gives its part back', () async {
    await app.nutrition.addMeal(_eat('a', _dish(), 0.25));
    await app.nutrition.addMeal(_eat('b', _dish(), 0.5));
    expect(left(), near(0.25));
    await app.nutrition.deleteMeal('b');
    expect(left(), near(0.75));
  });

  test('moving a meal and back leaves the rest alone', () async {
    await app.nutrition.addMeal(_eat('a', _dish(), 0.25));
    final moved = await app.nutrition.moveMeal(
      'a',
      from: _today,
      to: _yesterday,
      isIdTaken: (id) => id == 'a', // makes it a new record
    );
    expect(moved!.meal.id, isNot('a'));
    expect(left(), near(0.75));
    await app.nutrition.moveMeal(
      moved.meal.id,
      from: _yesterday,
      to: _today,
      undoing: moved,
    );
    expect(left(), near(0.75));
    expect(app.nutrition.dailyLogOf(_today).meals.single.cooked, (
      dishId: 'd',
      part: 0.25,
    ));
  });

  test('a copy counts as eaten while enough is left', () async {
    final meal = _eat('a', _dish(), 0.4);
    await app.nutrition.addMeal(meal);
    final copy = await app.nutrition.copyMeal(meal, day: _yesterday);
    expect(copy.cooked, meal.cooked);
    expect(left(), near(0.2));

    final unlinked = await app.nutrition.copyMeal(meal, day: _yesterday);
    expect(unlinked.cooked, isNull);
    expect(unlinked.calories, meal.calories);
    expect(left(), near(0.2));

    await app.nutrition.deleteMeal(copy.id, day: _yesterday);
    expect(left(), near(0.6));
  });

  test('a copy may take exactly what is left', () async {
    final meal = _eat('a', _dish(), 1 / 3);
    await app.nutrition.addMeal(meal);
    await app.nutrition.copyMeal(meal, day: _today);
    final last = await app.nutrition.copyMeal(meal, day: _today);
    expect(last.cooked, isNotNull);
    expect(left(), 0);
  });

  test('deleting the dish leaves its meals alone', () async {
    final meal = _eat('a', _dish(), 0.25);
    await app.nutrition.addMeal(meal);
    await app.library.deleteDish('d');
    expect(app.library.dishes, isEmpty);
    expect(app.nutrition.currentDailyLog.meals.single.toJson(), meal.toJson());
  });

  test('everything is still there after a restart', () async {
    await app.library.saveVessel(
      const Vessel(id: 'v', name: 'Pot', grams: 900),
    );
    await app.nutrition.addMeal(_eat('a', _dish(), 0.25));
    SharedPreferences.resetStatic();
    app = await create();
    expect(app.library.dishes.single.toJson(), _dish().toJson());
    expect(app.library.vessels.single.grams, 900);
    expect(left(), near(0.75));
  });

  test('a change that cannot be stored changes nothing', () async {
    await app.library.saveVessel(
      const Vessel(id: 'v', name: 'Pot', grams: 900),
    );
    prefs.fails = (key) => key == 'cooked_dishes' || key == 'vessels';
    await expectLater(
      app.library.updateDish('d', (d) => d.withFinished(true)),
      throwsStateError,
    );
    await expectLater(app.library.deleteDish('d'), throwsStateError);
    await expectLater(
      app.library.saveVessel(const Vessel(id: 'v', name: 'Pot', grams: 1)),
      throwsStateError,
    );
    expect(app.library.dishes.single.isFinished, isFalse);
    expect(app.library.vessels.single.grams, 900);
    prefs.fails = (_) => false;
    SharedPreferences.resetStatic();
    app = await create();
    expect(app.library.dishes.single.isFinished, isFalse);
    expect(app.library.vessels.single.grams, 900);
  });

  group('backup', () {
    test('carries dishes, vessels and shares', () async {
      await app.library.saveVessel(
        const Vessel(id: 'v', name: 'Pot', grams: 900),
      );
      await app.nutrition.addMeal(_eat('a', _dish(), 0.25));
      final backup = app.storage.buildBackupMap();
      await app.library.deleteDish('d');
      await app.library.deleteVessel('v');
      await app.nutrition.deleteMeal('a');

      await restore(backup);
      expect(app.library.dishes.single.toJson(), _dish().toJson());
      expect(app.library.vessels.single.name, 'Pot');
      expect(left(), near(0.75));
    });

    test('one from before dishes existed opens', () async {
      await restore({
        'version': 2,
        'dailyLogs': {
          '2026-06-02': {
            'date': '2026-06-02T00:00:00.000',
            'meals': [
              {
                'id': 'old',
                'name': 'Old meal',
                'calories': 300,
                'protein': 1,
                'carbs': 1,
                'fat': 1,
                'timestamp': '2026-06-02T08:00:00.000',
                'mealType': 0,
              },
            ],
            'goals': app.nutrition.defaultGoals.toJson(),
          },
        },
      });
      final meal = app.nutrition.currentDailyLog.meals.single;
      expect(meal.name, 'Old meal');
      expect(meal.cooked, isNull);
      expect(meal.toJson().keys, isNot(contains('cookedId')));
    });

    test('going back to the safety copy removes restored dishes', () async {
      final backup = app.storage.buildBackupMap();
      await app.library.deleteDish('d');
      prefs = PhonePrefs.install();
      SharedPreferences.resetStatic();
      app = await create();
      await restore(backup);
      expect(app.library.dishes, hasLength(1));
      final copy = (await app.storage.listSafetyCopies()).single;
      await restore(
        jsonDecode(copy.file.readAsStringSync()) as Map<String, dynamic>,
      );
      expect(app.library.dishes, isEmpty);
      expect(app.library.vessels, isEmpty);
    });

    test('a dish or a vessel alone counts as a record of the user', () {
      EncodedBackup encode(String key, Object json) =>
          StorageService.encodeStoredValues({
            key: jsonEncode([json]),
          });
      expect(StorageService.encodeStoredValues({}).hasUserRecords, isFalse);
      expect(encode('cooked_dishes', _dish().toJson()).hasUserRecords, isTrue);
      expect(
        encode(
          'vessels',
          const Vessel(id: 'v', name: 'Pot', grams: 900).toJson(),
        ).hasUserRecords,
        isTrue,
      );
    });
  });

  test('impossible optional values count as unknown', () {
    final json = _dish().toJson()
      ..['grams'] = -5
      ..['bowls'] = 'many';
    final dish = CookedDish.fromJson(json);
    expect(dish.weight, isNull);
    expect(dish.bowls, isNull);
    final meal = _eat('a', _dish(), 0.25).toJson()..['cookedPart'] = 'x';
    expect(Meal.fromJson(meal).cooked, isNull);
  });
}
