import '../l10n/app_l10n_ext.dart';
import '../l10n/app_localizations.dart';
import '../models/daily_log.dart';
import '../utils/days.dart';

/// One line per meal, or per day without meals. Custom nutrients get a column
/// each at the end. Starts with a byte order mark; without it Excel misreads
/// letters such as ş and ğ.
String buildCsv(List<DailyLog> logs, AppLocalizations l10n) {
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
      log.totalProtein.toStringAsFixed(1),
      log.totalCarbs.toStringAsFixed(1),
      log.totalFat.toStringAsFixed(1),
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
        meal.protein.toStringAsFixed(1),
        meal.carbs.toStringAsFixed(1),
        meal.fat.toStringAsFixed(1),
        meal.barcode ?? '',
        for (final name in nutrients)
          meal.extraNutrients[name]?.toStringAsFixed(1) ?? '',
      ]);
    }
  }
  return '\uFEFF${rows.map((row) => '${row.map(_escape).join(',')}\n').join()}';
}

String _escape(String value) => value.contains(RegExp('[,"\r\n]'))
    ? '"${value.replaceAll('"', '""')}"'
    : value;
