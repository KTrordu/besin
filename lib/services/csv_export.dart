import '../l10n/app_l10n_ext.dart';
import '../l10n/app_localizations.dart';
import '../models/daily_log.dart';
import '../utils/days.dart';

/// One line per meal, or per day without meals. Custom nutrients get a column
/// each at the end. Starts with a byte order mark; without it Excel misreads
/// letters such as ş and ğ.
///
/// English uses comma separated columns and decimal points. The other app
/// languages use semicolons and decimal commas, as Excel expects there.
String buildCsv(List<DailyLog> logs, AppLocalizations l10n) {
  final english = l10n.localeName.startsWith('en');
  final separator = english ? ',' : ';';
  String decimal(double value) {
    final text = value.toStringAsFixed(1);
    return english ? text : text.replaceFirst('.', ',');
  }

  final nutrients = {
    for (final log in logs)
      for (final meal in log.meals) ...meal.extraNutrients.keys,
  }.toList()..sort();

  final rows = <List<String>>[
    [
      l10n.csvDate,
      l10n.csvWorkout,
      l10n.csvCheatDay,
      l10n.csvWaterMl,
      l10n.csvTotalCalories,
      l10n.csvTotalProtein,
      l10n.csvTotalCarbs,
      l10n.csvTotalFat,
      l10n.csvMealCategory,
      l10n.csvMealName,
      l10n.calories,
      l10n.proteinG,
      l10n.carbsG,
      l10n.fatG,
      l10n.barcode,
      for (final name in nutrients) l10n.extraNutrientG(name),
    ],
  ];
  for (final log in logs) {
    final day = [
      dateKey(log.date),
      log.workoutType.l10nName(l10n),
      log.isCheatDay ? l10n.csvYes : l10n.csvNo,
      log.waterIntake.toString(),
      log.totalCalories.toStringAsFixed(0),
      decimal(log.totalProtein),
      decimal(log.totalCarbs),
      decimal(log.totalFat),
    ];
    if (log.meals.isEmpty) {
      rows.add([...day, ...List.filled(7 + nutrients.length, '')]);
    }
    for (final meal in log.meals) {
      rows.add([
        ...day,
        meal.mealType.l10nName(l10n),
        meal.name,
        meal.calories.toStringAsFixed(0),
        decimal(meal.protein),
        decimal(meal.carbs),
        decimal(meal.fat),
        meal.barcode ?? '',
        for (final name in nutrients)
          if (meal.extraNutrients[name] case final value?)
            decimal(value)
          else
            '',
      ]);
    }
  }

  final needsQuotes = RegExp('[$separator"\r\n]');
  String escape(String value) => value.contains(needsQuotes)
      ? '"${value.replaceAll('"', '""')}"'
      : value;
  final lines = rows.map((row) => '${row.map(escape).join(separator)}\n');
  return '\uFEFF${lines.join()}';
}
