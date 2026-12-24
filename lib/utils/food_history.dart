import '../models/daily_log.dart';
import '../models/meal.dart';
import '../models/saved_food.dart';
import 'name_order.dart';

/// A food chosen for a form, with the amount to start from.
class FoodPick {
  const FoodPick(
    this.food, {
    this.isSaved = true,
    this.quantity = 1,
    this.inGrams,
  });

  /// Values are for one serving.
  final SavedFood food;

  /// Whether [food] is in the library. Otherwise it only exists in the logs.
  final bool isSaved;

  /// Serving multiplier.
  final double quantity;

  /// Whether the amount is shown in grams; null leaves that to the form.
  final bool? inGrams;
}

/// What was eaten lately, worked out from the daily logs. Nothing of it is
/// stored.
class FoodHistory {
  /// [logs] are ordered from the oldest day to the newest. Without
  /// [lastAmounts] every food starts at one serving.
  FoodHistory(List<DailyLog> logs, this._library, {this.lastAmounts = true}) {
    for (final log in logs.reversed) {
      for (final meal in _newestFirst(log.meals.where(counts))) {
        if (meal.items.isEmpty) {
          _add(_perServing(meal), meal.quantity);
        } else {
          for (final item in meal.items.reversed) {
            _add(_foodOf(item, meal), item.quantity);
          }
        }
      }
    }
  }

  /// Whether the foods of [meal] are worth offering again. The ingredients of
  /// a cooked dish are not: nobody chose them or their amounts for that meal.
  static bool counts(Meal meal) => meal.cooked == null;

  /// How many days back the lists look, today included.
  static const days = 30;
  static const _maxListed = 8;

  final List<SavedFood> _library;
  final bool lastAmounts;

  /// By name, the last eaten first.
  final _eaten = <String, _Eaten>{};

  void _add(SavedFood food, double quantity) {
    if (food.name.trim().isEmpty) return;
    _eaten
        .putIfAbsent(nameKey(food.name), () => _Eaten(food, _valid(quantity)))
        .times++;
  }

  List<FoodPick> get recent => [
    for (final eaten in _eaten.values.take(_maxListed)) _pickOf(eaten),
  ];

  /// Foods eaten more than once that are not among [recent] already.
  List<FoodPick> get frequent {
    final often = [
      for (final (i, eaten) in _eaten.values.indexed)
        if (i >= _maxListed && eaten.times > 1) (i, eaten),
    ];
    // Equally often: the last eaten first.
    often.sort((a, b) {
      final byTimes = b.$2.times.compareTo(a.$2.times);
      return byTimes != 0 ? byTimes : a.$1.compareTo(b.$1);
    });
    return [for (final (_, eaten) in often.take(_maxListed)) _pickOf(eaten)];
  }

  /// Foods of the library and the logs whose name contains every word of
  /// [query]. Names that start with it come first.
  List<FoodPick> search(String query, String languageCode) {
    final wanted = searchKey(query).trim();
    final words = wanted.split(RegExp(r'\s+'));
    bool matches(String name) => words.every(searchKey(name).contains);
    final saved = {for (final food in _library) nameKey(food.name)};
    final found = [
      for (final food in _library)
        if (matches(food.name)) _pick(food, _eaten[nameKey(food.name)]),
      for (final MapEntry(key: name, value: eaten) in _eaten.entries)
        if (!saved.contains(name) && matches(eaten.food.name)) _pickOf(eaten),
    ];
    int rank(FoodPick pick) =>
        searchKey(pick.food.name).startsWith(wanted) ? 0 : 1;
    return found..sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      return byRank != 0
          ? byRank
          : compareNames(a.food.name, b.food.name, languageCode);
    });
  }

  /// The library knows better than the logs what a food contains.
  FoodPick _pickOf(_Eaten eaten) {
    final name = nameKey(eaten.food.name);
    final saved = _library.where((f) => nameKey(f.name) == name).firstOrNull;
    return _pick(saved ?? eaten.food, eaten, isSaved: saved != null);
  }

  FoodPick _pick(SavedFood food, _Eaten? eaten, {bool isSaved = true}) {
    if (eaten == null || !lastAmounts) return FoodPick(food, isSaved: isSaved);
    final before = eaten.food.servingGrams;
    final now = food.servingGrams;
    final inGrams = before != null && now != null;
    return FoodPick(
      food,
      isSaved: isSaved,
      quantity: inGrams
          ? eaten.quantity * before / now
          : before == null && now == null
          ? eaten.quantity
          : 1,
      inGrams: inGrams ? true : null,
    );
  }
}

class _Eaten {
  _Eaten(this.food, this.quantity);

  /// As last eaten, for one serving.
  final SavedFood food;
  final double quantity;
  int times = 0;
}

/// Identifies a food by its name, ignoring case.
String nameKey(String name) => name.trim().replaceAll('İ', 'i').toLowerCase();

/// Very old meals may have a quantity that nothing can be divided by.
double _valid(double quantity) =>
    quantity.isFinite && quantity > 0 ? quantity : 1;

List<Meal> _newestFirst(Iterable<Meal> meals) {
  int minutes(Meal m) => m.mealTime.hour * 60 + m.mealTime.minute;
  final indexed = meals.indexed.toList()
    ..sort((a, b) {
      final byTime = minutes(b.$2).compareTo(minutes(a.$2));
      return byTime != 0 ? byTime : b.$1.compareTo(a.$1);
    });
  return [for (final (_, meal) in indexed) meal];
}

/// A meal stores totals.
SavedFood _perServing(Meal meal) {
  final servings = _valid(meal.quantity);
  return SavedFood(
    id: 'eaten_${meal.id}',
    name: meal.name,
    calories: meal.calories / servings,
    protein: meal.protein / servings,
    carbs: meal.carbs / servings,
    fat: meal.fat / servings,
    barcode: meal.barcode,
    extraNutrients: {
      for (final e in meal.extraNutrients.entries) e.key: e.value / servings,
    },
    servingGrams: meal.servingGrams,
    createdAt: meal.timestamp,
  );
}

/// The items of a group are for one serving already.
SavedFood _foodOf(MealItem item, Meal meal) => SavedFood(
  id: 'eaten_${item.id}',
  name: item.name,
  calories: item.calories,
  protein: item.protein,
  carbs: item.carbs,
  fat: item.fat,
  extraNutrients: item.extraNutrients,
  servingGrams: item.servingGrams,
  createdAt: meal.timestamp,
);
