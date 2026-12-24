import 'package:flutter/material.dart';
import '../utils/number_input.dart';

enum MealType { breakfast, lunch, dinner, snack, extra }

/// The type a new meal gets for the time it is eaten at.
MealType mealTypeAt(TimeOfDay time) => switch (time.hour) {
  >= 5 && < 11 => MealType.breakfast,
  >= 11 && < 16 => MealType.lunch,
  >= 16 && < 22 => MealType.dinner,
  _ => MealType.snack,
};

// One food inside a named meal group. Macro values are per single serving;
// [quantity] is the serving multiplier applied when aggregating the group.
class MealItem {
  final String id;
  final String name;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double quantity;

  /// Custom nutrients per single serving. Empty in records saved before groups
  /// carried them.
  final Map<String, double> extraNutrients;

  /// Weight of one serving in grams (or ml), so [quantity] × this is the amount
  /// eaten. Null when unknown, as in every record saved before it existed.
  final double? servingGrams;

  const MealItem({
    required this.id,
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.quantity = 1.0,
    this.extraNutrients = const {},
    this.servingGrams,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'quantity': quantity,
        if (extraNutrients.isNotEmpty) 'extraNutrients': extraNutrients,
        'servingGrams': ?servingGrams,
      };

  factory MealItem.fromJson(Map<String, dynamic> json) => MealItem(
        id: json['id'] as String,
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

  MealItem copyWith({
    String? name,
    double? calories,
    double? protein,
    double? carbs,
    double? fat,
    double? quantity,
    Map<String, double>? extraNutrients,
    double? servingGrams,
  }) =>
      MealItem(
        id: id,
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

/// The share of a cooked dish that a meal is: [part] of the whole dish.
typedef CookedShare = ({String dishId, double part});

class Meal {
  final String id;
  final String name;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final DateTime timestamp;
  final TimeOfDay mealTime;
  final MealType mealType;
  final bool isFavorite;
  final double quantity;
  final String? barcode;
  final Map<String, double> extraNutrients;

  /// Weight of one serving in grams (or ml). Null when unknown and for groups,
  /// whose [items] carry their own.
  final double? servingGrams;

  /// Non-empty means this Meal is a named group ("öğün") of foods. The
  /// stored calories/protein/carbs/fat are the aggregated item totals
  /// (denormalized at save time via [Meal.fromItems]) so every consumer of
  /// meal totals keeps working unchanged.
  final List<MealItem> items;

  /// Set when the meal was taken from a cooked dish. What is left of the dish
  /// is worked out from these, so the share stays the same when the foods of
  /// the meal are edited. The dish itself may be deleted.
  final CookedShare? cooked;

  const Meal({
    required this.id,
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.timestamp,
    this.mealTime = const TimeOfDay(hour: 12, minute: 0),
    required this.mealType,
    this.isFavorite = false,
    this.quantity = 1.0,
    this.barcode,
    this.extraNutrients = const {},
    this.servingGrams,
    this.items = const [],
    this.cooked,
  });

  /// Single source of truth for building a group meal: totals are always
  /// recomputed from [items] so they can never drift.
  factory Meal.fromItems({
    required String id,
    required String name,
    required List<MealItem> items,
    required DateTime timestamp,
    TimeOfDay mealTime = const TimeOfDay(hour: 12, minute: 0),
    required MealType mealType,
    CookedShare? cooked,
  }) {
    final extraNutrients = <String, double>{};
    for (final item in items) {
      item.extraNutrients.forEach((key, value) {
        extraNutrients[key] =
            (extraNutrients[key] ?? 0) + value * item.quantity;
      });
    }
    return Meal(
      id: id,
      name: name,
      calories: items.fold(0.0, (s, i) => s + i.calories * i.quantity),
      protein: items.fold(0.0, (s, i) => s + i.protein * i.quantity),
      carbs: items.fold(0.0, (s, i) => s + i.carbs * i.quantity),
      fat: items.fold(0.0, (s, i) => s + i.fat * i.quantity),
      timestamp: timestamp,
      mealTime: mealTime,
      mealType: mealType,
      extraNutrients: extraNutrients,
      items: items,
      cooked: cooked,
    );
  }

  /// A separate record of the same meal. Its foods get ids of their own too.
  /// Without [keepsCooked] it no longer counts as taken from a cooked dish.
  Meal duplicate({
    required String id,
    required DateTime timestamp,
    bool keepsCooked = true,
  }) => Meal(
        id: id,
        name: name,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
        timestamp: timestamp,
        mealTime: mealTime,
        mealType: mealType,
        isFavorite: isFavorite,
        quantity: quantity,
        barcode: barcode,
        extraNutrients: Map.of(extraNutrients),
        servingGrams: servingGrams,
        items: [
          for (final (i, item) in items.indexed)
            MealItem(
              id: 'item_${id}_$i',
              name: item.name,
              calories: item.calories,
              protein: item.protein,
              carbs: item.carbs,
              fat: item.fat,
              quantity: item.quantity,
              extraNutrients: Map.of(item.extraNutrients),
              servingGrams: item.servingGrams,
            ),
        ],
        cooked: keepsCooked ? cooked : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'timestamp': timestamp.toIso8601String(),
        'mealTimeHour': mealTime.hour,
        'mealTimeMinute': mealTime.minute,
        'mealType': mealType.index,
        'isFavorite': isFavorite,
        'quantity': quantity,
        'barcode': barcode,
        'extraNutrients': extraNutrients,
        'servingGrams': ?servingGrams,
        if (items.isNotEmpty)
          'items': items.map((i) => i.toJson()).toList(),
        if (cooked case final share?) ...{
          'cookedId': share.dishId,
          'cookedPart': share.part,
        },
      };

  /// Anything unreadable only loses the link, never the meal.
  static CookedShare? _cookedFromJson(Map<String, dynamic> json) =>
      switch ((json['cookedId'], positiveFromJson(json['cookedPart']))) {
        (final String dishId, final double part) => (
          dishId: dishId,
          part: part,
        ),
        _ => null,
      };

  factory Meal.fromJson(Map<String, dynamic> json) {
    final ts = DateTime.parse(json['timestamp'] as String);
    final TimeOfDay mt;
    if (json['mealTimeHour'] != null) {
      mt = TimeOfDay(
        hour: json['mealTimeHour'] as int,
        minute: (json['mealTimeMinute'] as int?) ?? 0,
      );
    } else {
      // Backward compat: derive from the stored timestamp
      mt = TimeOfDay(hour: ts.hour, minute: ts.minute);
    }
    return Meal(
      id: json['id'] as String,
      name: json['name'] as String,
      calories: (json['calories'] as num).toDouble(),
      protein: (json['protein'] as num).toDouble(),
      carbs: (json['carbs'] as num).toDouble(),
      fat: (json['fat'] as num).toDouble(),
      timestamp: ts,
      mealTime: mt,
      mealType: MealType.values[json['mealType'] as int],
      isFavorite: json['isFavorite'] as bool? ?? false,
      quantity: (json['quantity'] as num?)?.toDouble() ?? 1.0,
      barcode: json['barcode'] as String?,
      extraNutrients:
          (json['extraNutrients'] as Map<String, dynamic>?)?.map(
                (k, v) => MapEntry(k, (v as num).toDouble()),
              ) ??
              const {},
      servingGrams: servingGramsFromJson(json['servingGrams']),
      items: (json['items'] as List<dynamic>?)
              ?.map((i) => MealItem.fromJson(i as Map<String, dynamic>))
              .toList() ??
          const [],
      cooked: _cookedFromJson(json),
    );
  }

  Meal copyWith({
    String? name,
    double? calories,
    double? protein,
    double? carbs,
    double? fat,
    DateTime? timestamp,
    TimeOfDay? mealTime,
    MealType? mealType,
    bool? isFavorite,
    double? quantity,
    String? barcode,
    Map<String, double>? extraNutrients,
    double? servingGrams,
    List<MealItem>? items,
  }) =>
      Meal(
        id: id,
        name: name ?? this.name,
        calories: calories ?? this.calories,
        protein: protein ?? this.protein,
        carbs: carbs ?? this.carbs,
        fat: fat ?? this.fat,
        timestamp: timestamp ?? this.timestamp,
        mealTime: mealTime ?? this.mealTime,
        mealType: mealType ?? this.mealType,
        isFavorite: isFavorite ?? this.isFavorite,
        quantity: quantity ?? this.quantity,
        barcode: barcode ?? this.barcode,
        extraNutrients: extraNutrients ?? this.extraNutrients,
        servingGrams: servingGrams ?? this.servingGrams,
        items: items ?? this.items,
        cooked: cooked,
      );
}
