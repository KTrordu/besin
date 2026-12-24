import '../l10n/app_localizations.dart';
import '../models/cooked_dish.dart';
import '../providers/nutrition_provider.dart';
import '../utils/number_input.dart';

/// [part] of [dish] in every unit that is known: "1050 kcal · 2100 g · 3.5
/// bowls".
String dishAmountLabel(AppLocalizations l10n, CookedDish dish, double part) => [
  '${(dish.totalCalories * part).toStringAsFixed(0)} kcal',
  if (dish.gramsOf(part) case final grams?) '${grams.toStringAsFixed(0)} g',
  if (dish.bowlsOf(part) case final bowls?)
    l10n.bowlCount(bowls, formatNutrient(bowls)),
].join(' · ');

/// Whether there is something of [dish] left to eat.
bool isDishOpen(CookedDish dish, NutritionProvider nutrition) =>
    !dish.isFinished && nutrition.partLeftOf(dish.id) > 0;
