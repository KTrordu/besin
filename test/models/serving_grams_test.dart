import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/recipe.dart';
import 'package:kalori_takip/models/saved_food.dart';

final _values = {
  'id': 'x',
  'name': 'Oats',
  'calories': 400,
  'protein': 1,
  'carbs': 1,
  'fat': 1,
  'quantity': 1.5,
  'mealType': 0,
  'timestamp': '2026-06-01T12:00:00.000',
};

/// The weight of a serving after reading and after writing, for each model.
final _models =
    <String, (double?, Map<String, dynamic>) Function(Map<String, dynamic>)>{
      'Meal': (j) {
        final m = Meal.fromJson(j);
        return (m.copyWith(name: 'y').servingGrams, m.toJson());
      },
      'MealItem': (j) {
        final m = MealItem.fromJson(j);
        return (m.copyWith(name: 'y').servingGrams, m.toJson());
      },
      'RecipeIngredient': (j) {
        final m = RecipeIngredient.fromJson(j);
        return (m.copyWith(name: 'y').servingGrams, m.toJson());
      },
      'SavedFood': (j) {
        final m = SavedFood.fromJson(j);
        return (m.copyWith(name: 'y').servingGrams, m.toJson());
      },
    };

void main() {
  for (final MapEntry(key: name, value: read) in _models.entries) {
    test('$name keeps the weight of a serving', () {
      final (grams, json) = read({..._values, 'servingGrams': 30});
      expect(grams, 30);
      expect(jsonDecode(jsonEncode(json))['servingGrams'], 30);
    });

    test('$name ignores a missing or unusable weight', () {
      expect(read(_values).$1, null);
      for (final bad in [0, -5, 'abc', '30', true, null, <int>[]]) {
        final (grams, json) = read({..._values, 'servingGrams': bad});
        expect(grams, null, reason: '$bad');
        expect(json.containsKey('servingGrams'), false);
      }
    });
  }
}
