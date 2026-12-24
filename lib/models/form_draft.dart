import '../utils/days.dart';

/// The form a draft belongs to. Stored by name.
enum DraftKind {
  meal,
  mealGroup,

  /// Logging a recipe as a meal.
  recipeMeal,
  recipe,
  savedFood,

  /// Cooking a recipe.
  cook,

  /// Logging a part of a cooked dish as a meal.
  dishMeal;

  /// Whether the form writes to a day.
  bool get isMeal => switch (this) {
    meal || mealGroup || recipeMeal || dishMeal => true,
    recipe || savedFood || cook => false,
  };
}

/// Identifies a form: its kind, the day it writes to, and the record being
/// edited or, if the form uses one, the recipe or cooked dish.
String draftKey(DraftKind kind, {DateTime? day, String? recordId}) =>
    '${kind.name}|${day == null ? '' : dateKey(day)}|${recordId ?? ''}';

/// The unsaved contents of a form.
class FormDraft {
  const FormDraft({
    required this.kind,
    this.day,
    this.recordId,
    required this.newId,
    required this.updatedAt,
    required this.state,
  });

  final DraftKind kind;
  final DateTime? day;
  final String? recordId;

  /// The id a new record gets when this form is saved. A record that already
  /// has it means the form was saved, even if the draft is still around.
  final String newId;
  final DateTime updatedAt;

  /// Whatever the form needs to continue, safe for JSON.
  final Map<String, dynamic> state;

  String get key => draftKey(kind, day: day, recordId: recordId);

  /// The name typed so far, or null.
  String? get name {
    final name = state['name'];
    return name is String && name.trim().isNotEmpty ? name.trim() : null;
  }

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    if (day != null) 'day': dateKey(day!),
    'recordId': ?recordId,
    'newId': newId,
    'updatedAt': updatedAt.toIso8601String(),
    'state': state,
  };

  factory FormDraft.fromJson(Map<String, dynamic> json) {
    final kind = DraftKind.values.byName(json['kind'] as String);
    final day = json['day'] as String?;
    if (kind.isMeal && day == null) throw const FormatException('no_day');
    return FormDraft(
      kind: kind,
      day: day == null ? null : DateTime.parse(day),
      recordId: json['recordId'] as String?,
      newId: json['newId'] as String,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      state: json['state'] as Map<String, dynamic>,
    );
  }
}
