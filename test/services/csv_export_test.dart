import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/l10n/app_localizations.dart';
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

  group('separators follow the app language', () {
    List<String> lines(AppLocalizations l10n) {
      final csv = buildCsv([
        DailyLog(
          date: DateTime(2026, 6, 1),
          goals: DailyGoals.defaultGoals,
          meals: [
            _meal('Çorba; sıcak', {'Lif': 1.5}),
            _meal('Pilav, sade', {}),
            _meal('"Ev" ekmeği', {}),
          ],
        ),
      ], l10n);
      expect(csv.codeUnitAt(0), 0xFEFF);
      return csv.substring(1).trimRight().split('\n');
    }

    test('Turkish uses semicolons and decimal commas', () {
      final tr = lookupAppLocalizations(const Locale('tr'));
      final rows = lines(tr);
      expect(
        rows[0],
        startsWith('${tr.csvDate};${tr.csvWorkout};${tr.csvCheatDay};'),
      );
      expect(rows[0].split(';'), hasLength(16));
      expect(rows[1], startsWith('2026-06-01;'));
      expect(rows[1], contains(';0;300;15,0;30,0;9,0;'));
      expect(rows[1], endsWith(';"Çorba; sıcak";100;5,0;10,0;3,0;;1,5'));
      expect(rows[2], endsWith(';Pilav, sade;100;5,0;10,0;3,0;;'));
      expect(rows[3], endsWith(';"""Ev"" ekmeği";100;5,0;10,0;3,0;;'));
    });

    test('English keeps commas and decimal points', () {
      final rows = lines(en);
      expect(rows[0], startsWith('${en.csvDate},${en.csvWorkout},'));
      expect(rows[1], contains(',0,300,15.0,30.0,9.0,'));
      expect(rows[1], endsWith(',Çorba; sıcak,100,5.0,10.0,3.0,,1.5'));
      expect(rows[2], endsWith(',"Pilav, sade",100,5.0,10.0,3.0,,'));
      expect(rows[3], endsWith(',"""Ev"" ekmeği",100,5.0,10.0,3.0,,'));
    });

    test('every other language uses the Turkish format', () {
      for (final locale in AppLocalizations.supportedLocales) {
        if (locale.languageCode == 'en') continue;
        final rows = lines(lookupAppLocalizations(locale));
        expect(rows[1], contains(';15,0;30,0;9,0;'), reason: '$locale');
      }
    });
  });
}
