import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/daily_log.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/saved_food.dart';
import 'package:kalori_takip/utils/food_history.dart';

final _day = DateTime(2026, 6, 1);

Meal _meal(
  String name, {
  int hour = 12,
  double calories = 100,
  double quantity = 1,
  double? servingGrams,
  Map<String, double> extraNutrients = const {},
}) => Meal(
  id: 'm_$name$hour',
  name: name,
  calories: calories,
  protein: 30,
  carbs: 0,
  fat: 0,
  quantity: quantity,
  servingGrams: servingGrams,
  extraNutrients: extraNutrients,
  mealTime: TimeOfDay(hour: hour, minute: 0),
  timestamp: _day,
  mealType: MealType.lunch,
);

SavedFood _food(String name, {double calories = 1, double? servingGrams}) =>
    SavedFood(
      id: 'f_$name',
      name: name,
      calories: calories,
      protein: 0,
      carbs: 0,
      fat: 0,
      servingGrams: servingGrams,
      createdAt: _day,
    );

/// One log per list of meals, the oldest first.
List<DailyLog> _logs(List<List<Meal>> days) => [
  for (final (i, meals) in days.indexed)
    DailyLog(
      date: DateTime(2026, 6, i + 1),
      meals: meals,
      goals: DailyGoals.defaultGoals,
    ),
];

List<String> _names(List<FoodPick> picks) => [
  for (final pick in picks) pick.food.name,
];

void main() {
  test('last eaten first, by day and then by time', () {
    final history = FoodHistory(
      _logs([
        [_meal('Old', hour: 23)],
        [_meal('Evening', hour: 20), _meal('Morning', hour: 8)],
      ]),
      const [],
    );
    expect(_names(history.recent), ['Evening', 'Morning', 'Old']);
  });

  test('foods inside a group count, the group itself does not', () {
    final group = Meal.fromItems(
      id: 'g',
      name: 'Breakfast plate',
      items: const [
        MealItem(
          id: 'i',
          name: 'Egg',
          calories: 78,
          protein: 6,
          carbs: 1,
          fat: 5,
          quantity: 3,
        ),
      ],
      timestamp: _day,
      mealType: MealType.breakfast,
    );
    final pick = FoodHistory(
      _logs([
        [group],
      ]),
      const [],
    ).recent.single;
    expect(pick.food.name, 'Egg');
    expect(pick.food.calories, 78);
    expect(pick.quantity, 3);
  });

  test('foods of a meal from a cooked dish do not count', () {
    Meal plate(int hour, double quantity, {CookedShare? cooked}) =>
        Meal.fromItems(
          id: 'g$hour',
          name: 'Stew',
          items: [
            for (final name in ['Meat', if (cooked != null) 'Salt'])
              MealItem(
                id: 'i_$name$hour',
                name: name,
                calories: 200,
                protein: 20,
                carbs: 0,
                fat: 10,
                quantity: quantity,
              ),
          ],
          timestamp: _day,
          mealTime: TimeOfDay(hour: hour, minute: 0),
          mealType: MealType.dinner,
          cooked: cooked,
        );
    const share = (dishId: 'd', part: 0.1);
    final others = [for (var i = 0; i < 8; i++) _meal('Food $i', hour: 13)];
    final history = FoodHistory(
      _logs([
        // Straight from a recipe: no share of a dish.
        [plate(12, 2)],
        [
          ...others,
          plate(19, 0.13, cooked: share),
          plate(20, 0.17, cooked: share),
        ],
      ]),
      const [],
    );
    expect(_names(history.recent), [
      for (final meal in others.reversed) meal.name,
    ]);
    // Eaten once, not three times.
    expect(history.frequent, isEmpty);
    expect(history.search('salt', 'en'), isEmpty);
    expect(history.search('meat', 'en').single.quantity, 2);
  });

  test('a name appears once, whatever its case, with the last amount', () {
    final history = FoodHistory(
      _logs([
        [_meal('SÜT', quantity: 5)],
        [_meal('Süt ', quantity: 2), _meal('İncir', hour: 9)],
        [_meal('incir', hour: 9)],
      ]),
      const [],
    );
    expect(_names(history.recent), ['incir', 'Süt ']);
    expect(history.recent.last.quantity, 2);
  });

  test('at most 8 each, and no food in both lists', () {
    final names = [for (var i = 0; i < 20; i++) 'Food $i'];
    final all = [for (final name in names) _meal(name)];
    final history = FoodHistory(
      _logs([
        [...all, _meal('Once'), _meal('Food 3', hour: 1)],
        all,
      ]),
      const [],
    );
    expect(history.recent, hasLength(8));
    expect(history.frequent, hasLength(8));
    expect(history.frequent.first.food.name, 'Food 3');
    final shown = _names([...history.recent, ...history.frequent]);
    expect(shown.toSet(), hasLength(16));
    expect(shown, isNot(contains('Once')));
  });

  test('a food outside the library gets the values of one serving', () {
    final pick = FoodHistory(
      _logs([
        [
          _meal(
            'Soup',
            calories: 300,
            quantity: 1.5,
            extraNutrients: {'Fiber': 3},
          ),
        ],
      ]),
      const [],
    ).recent.single;
    expect(pick.isSaved, false);
    expect(pick.food.calories, 200);
    expect(pick.food.protein, 20);
    expect(pick.food.extraNutrients, {'Fiber': 2});
    expect(pick.quantity, 1.5);
  });

  test('a stored quantity of 0 counts as one serving', () {
    final pick = FoodHistory(
      _logs([
        [_meal('Soup', quantity: 0)],
      ]),
      const [],
    ).recent.single;
    expect(pick.food.calories, 100);
    expect(pick.quantity, 1);
  });

  for (final (name, eatenGrams, savedGrams, quantity) in [
    ('the same grams', 100.0, 50.0, 3.0),
    ('the same servings', null, null, 1.5),
    ('one serving when only the log knows grams', 100.0, null, 1.0),
    ('one serving when only the library knows grams', null, 50.0, 1.0),
  ]) {
    test('library values with $name', () {
      final pick = FoodHistory(
        _logs([
          [_meal('soup', quantity: 1.5, servingGrams: eatenGrams)],
        ]),
        [_food('Soup', calories: 42, servingGrams: savedGrams)],
      ).recent.single;
      expect(pick.isSaved, true);
      expect(pick.food.calories, 42);
      expect(pick.quantity, quantity);
    });
  }

  test('"sut" finds "Süt", in the library and in the logs', () {
    final history = FoodHistory(
      _logs([
        [_meal('Sütlaç'), _meal('IŞKIN'), _meal('Su')],
      ]),
      [_food('Yarım yağlı süt'), _food('Süt')],
    );
    expect(_names(history.search('sut', 'tr')), [
      'Süt',
      'Sütlaç',
      'Yarım yağlı süt',
    ]);
    expect(_names(history.search('SÜT yag', 'tr')), ['Yarım yağlı süt']);
    expect(_names(history.search('ışk', 'tr')), ['IŞKIN']);
    expect(_names(history.search('iskin', 'tr')), ['IŞKIN']);
    expect(history.search('xyz', 'tr'), isEmpty);
  });

  test('the type of a meal follows the hour', () {
    MealType at(int hour, int minute) =>
        mealTypeAt(TimeOfDay(hour: hour, minute: minute));
    expect(at(4, 59), MealType.snack);
    expect(at(5, 0), MealType.breakfast);
    expect(at(10, 59), MealType.breakfast);
    expect(at(11, 0), MealType.lunch);
    expect(at(15, 59), MealType.lunch);
    expect(at(16, 0), MealType.dinner);
    expect(at(21, 59), MealType.dinner);
    expect(at(22, 0), MealType.snack);
    expect(at(0, 0), MealType.snack);
  });
}
