import '../utils/number_input.dart';
import 'meal.dart';

// A recipe built from saved foods. Ingredients embed a snapshot of the food's
// nutrition values so the recipe never breaks when a library food is deleted
// and never changes silently when one is edited. [foodId] is provenance only.
class RecipeIngredient {
  final String id;
  final String? foodId;
  final String name;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  /// Serving multiplier — same semantics as Meal.quantity.
  final double quantity;

  /// Custom nutrients per single serving. Empty in records saved before
  /// recipes carried them.
  final Map<String, double> extraNutrients;

  /// Weight of one serving in grams (or ml), so [quantity] × this is the amount
  /// used. Null when unknown, as in every record saved before it existed.
  final double? servingGrams;

  const RecipeIngredient({
    required this.id,
    this.foodId,
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.quantity = 1.0,
    this.extraNutrients = const {},
    this.servingGrams,
  });

  RecipeIngredient.fromItem(MealItem item, {this.foodId})
    : id = item.id,
      name = item.name,
      calories = item.calories,
      protein = item.protein,
      carbs = item.carbs,
      fat = item.fat,
      quantity = item.quantity,
      extraNutrients = item.extraNutrients,
      servingGrams = item.servingGrams;

  /// The same food as part of a meal.
  MealItem toItem({String? id, double? quantity}) => MealItem(
        id: id ?? this.id,
        name: name,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
        quantity: quantity ?? this.quantity,
        extraNutrients: extraNutrients,
        servingGrams: servingGrams,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'foodId': foodId,
        'name': name,
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'quantity': quantity,
        if (extraNutrients.isNotEmpty) 'extraNutrients': extraNutrients,
        'servingGrams': ?servingGrams,
      };

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) =>
      RecipeIngredient(
        id: json['id'] as String,
        foodId: json['foodId'] as String?,
        name: json['name'] as String,
        calories: (json['calories'] as num).toDouble(),
        protein: (json['protein'] as num?)?.toDouble() ?? 0,
        carbs: (json['carbs'] as num?)?.toDouble() ?? 0,
        fat: (json['fat'] as num?)?.toDouble() ?? 0,
        quantity: (json['quantity'] as num?)?.toDouble() ?? 1.0,
        extraNutrients:
            (json['extraNutrients'] as Map<String, dynamic>?)?.map(
                  (k, v) => MapEntry(k, (v as num).toDouble()),
                ) ??
                const {},
        servingGrams: servingGramsFromJson(json['servingGrams']),
      );

  RecipeIngredient copyWith({
    String? name,
    double? calories,
    double? protein,
    double? carbs,
    double? fat,
    double? quantity,
    Map<String, double>? extraNutrients,
    double? servingGrams,
  }) =>
      RecipeIngredient(
        id: id,
        foodId: foodId,
        name: name ?? this.name,
        calories: calories ?? this.calories,
        protein: protein ?? this.protein,
        carbs: carbs ?? this.carbs,
        fat: fat ?? this.fat,
        quantity: quantity ?? this.quantity,
        extraNutrients: extraNutrients ?? this.extraNutrients,
        servingGrams: servingGrams ?? this.servingGrams,
      );
}

class Recipe {
  final String id;
  final String name;
  final List<RecipeIngredient> ingredients;
  final DateTime createdAt;

  /// How many servings all [ingredients] together make. Null when unknown, as
  /// in every record saved before it existed.
  final double? servings;

  const Recipe({
    required this.id,
    required this.name,
    required this.ingredients,
    required this.createdAt,
    this.servings,
  });

  /// Anything that could not be entered in the form counts as unknown, so it
  /// never makes a recipe unreadable.
  static double? _servingsFromJson(Object? json) =>
      json is num && json > 0 && json <= QuantityController.maxServings
          ? json.toDouble()
          : null;

  double get totalCalories =>
      ingredients.fold(0, (s, i) => s + i.calories * i.quantity);
  double get totalProtein =>
      ingredients.fold(0, (s, i) => s + i.protein * i.quantity);
  double get totalCarbs =>
      ingredients.fold(0, (s, i) => s + i.carbs * i.quantity);
  double get totalFat =>
      ingredients.fold(0, (s, i) => s + i.fat * i.quantity);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'ingredients': ingredients.map((i) => i.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'servings': ?servings,
      };

  factory Recipe.fromJson(Map<String, dynamic> json) => Recipe(
        id: json['id'] as String,
        name: json['name'] as String,
        ingredients: (json['ingredients'] as List<dynamic>? ?? const [])
            .map((i) => RecipeIngredient.fromJson(i as Map<String, dynamic>))
            .toList(),
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'] as String)
            : DateTime.now(),
        servings: _servingsFromJson(json['servings']),
      );

  Recipe copyWith({String? name, List<RecipeIngredient>? ingredients}) =>
      Recipe(
        id: id,
        name: name ?? this.name,
        ingredients: ingredients ?? this.ingredients,
        createdAt: createdAt,
        servings: servings,
      );
}
