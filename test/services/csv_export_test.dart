import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/daily_log.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/services/csv_export.dart';

import '../helpers/test_app.dart';

Meal _meal(String name, Map<String, double> extraNutrients) => Meal(
  id: name,
  name: name,
  calories: 100,
  protein: 5,
  carbs: 10,
  fat: 3,
  timestamp: DateTime(2026, 6, 1),
  mealType: MealType.lunch,
  extraNutrients: extraNutrients,
);

void main() {
  test('has a byte order mark and a column per custom nutrient', () {
    final csv = buildCsv([
      DailyLog(
        date: DateTime(2026, 6, 1),
        goals: DailyGoals.defaultGoals,
        meals: [
          _meal('Şehriye, "ev"', {'Sodium': 1.25, 'Fiber': 4}),
          _meal('Yoğurt', {}),
        ],
      ),
      DailyLog(
        date: DateTime(2026, 6, 2),
        goals: DailyGoals.defaultGoals,
        meals: const [],
      ),
    ], en);
    expect(csv.codeUnitAt(0), 0xFEFF);
    final lines = csv.trimRight().split('\n');
    expect(lines, hasLength(4));
    expect(
      lines[0],
      endsWith(',${en.extraNutrientG('Fiber')},${en.extraNutrientG('Sodium')}'),
    );
    expect(lines[1], contains('"Şehriye, ""ev"""'));
    expect(lines[1], endsWith(',,4.0,1.3'));
    expect(lines[2], endsWith('3.0,,,'));
    final columns = lines[0].split(',').length;
    expect(lines[2].split(','), hasLength(columns));
    expect(lines[3].split(','), hasLength(columns));
    expect(lines[3], startsWith('2026-06-02,'));
  });
}
