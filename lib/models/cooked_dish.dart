import '../utils/number_input.dart';
import 'meal.dart';
import 'recipe.dart';

/// Net [grams] of a dish in the pot at the moment it was weighed, when [part]
/// of the whole dish was left. Water boils away, so the grams of a dish change
/// while its calories do not: only the two together say what a gram is worth.
typedef DishWeight = ({double grams, double part});

/// A recipe as it was cooked on one day. The [ingredients] are copies and hold
/// the amounts of the whole dish, so the recipe can change or go away.
///
/// What is left is not stored. It follows from the shares of the meals, see
/// [Meal.cooked]: `NutritionProvider.partLeftOf`.
class CookedDish {
  const CookedDish({
    required this.id,
    required this.name,
    required this.ingredients,
    required this.cookedAt,
    this.weight,
    this.bowls,
    this.isFinished = false,
  });

  final String id;
  final String name;
  final List<RecipeIngredient> ingredients;
  final DateTime cookedAt;

  /// The last weighing. Null until the dish has been weighed.
  final DishWeight? weight;

  /// How many bowls the whole dish makes. Null when unknown.
  final double? bowls;

  /// The user is done with it, whatever is left.
  final bool isFinished;

  double get totalCalories =>
      ingredients.fold(0, (s, i) => s + i.calories * i.quantity);

  /// The grams that [part] of the dish weighs now; null when not weighed.
  double? gramsOf(double part) => switch (weight) {
    final w? => part * w.grams / w.part,
    null => null,
  };

  /// The part of the dish that [grams] are; null when not weighed.
  double? partOfGrams(double grams) => switch (weight) {
    final w? => grams * w.part / w.grams,
    null => null,
  };

  /// The bowls that [part] of the dish fills; null when unknown.
  double? bowlsOf(double part) => switch (bowls) {
    final b? => part * b,
    null => null,
  };

  /// The foods in [part] of the dish.
  List<MealItem> itemsOf(double part, {required String idPrefix}) => [
    for (final (i, ing) in ingredients.indexed)
      ing.toItem(id: '${idPrefix}_$i', quantity: ing.quantity * part),
  ];

  CookedDish withWeight(DishWeight weight) => _with(weight: weight);

  /// Null when it is not known how many bowls the dish makes.
  CookedDish withBowls(double? bowls) => CookedDish(
    id: id,
    name: name,
    ingredients: ingredients,
    cookedAt: cookedAt,
    weight: weight,
    bowls: bowls,
    isFinished: isFinished,
  );

  CookedDish withFinished(bool isFinished) => _with(isFinished: isFinished);

  CookedDish _with({DishWeight? weight, bool? isFinished}) => CookedDish(
    id: id,
    name: name,
    ingredients: ingredients,
    cookedAt: cookedAt,
    weight: weight ?? this.weight,
    bowls: bowls,
    isFinished: isFinished ?? this.isFinished,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'ingredients': [for (final i in ingredients) i.toJson()],
    'cookedAt': cookedAt.toIso8601String(),
    if (weight case final w?) ...{'grams': w.grams, 'gramsPart': w.part},
    'bowls': ?bowls,
    if (isFinished) 'finished': true,
  };

  /// An impossible weight or number of bowls counts as unknown.
  factory CookedDish.fromJson(Map<String, dynamic> json) {
    final grams = positiveFromJson(json['grams']);
    final part = positiveFromJson(json['gramsPart']);
    return CookedDish(
      id: json['id'] as String,
      name: json['name'] as String,
      ingredients: [
        for (final i in json['ingredients'] as List<dynamic>)
          RecipeIngredient.fromJson(i as Map<String, dynamic>),
      ],
      cookedAt: DateTime.parse(json['cookedAt'] as String),
      weight: grams != null && part != null && part <= 1
          ? (grams: grams, part: part)
          : null,
      bowls: positiveFromJson(json['bowls']),
      isFinished: json['finished'] == true,
    );
  }
}
