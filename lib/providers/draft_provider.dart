import 'package:flutter/foundation.dart';
import '../models/form_draft.dart';
import '../services/storage_service.dart';
import 'food_library_provider.dart';
import 'nutrition_provider.dart';

/// Owns the contents of forms that were left without saving. Drafts are a
/// convenience: a damaged one is dropped and never stops the app.
class DraftProvider extends ChangeNotifier {
  DraftProvider({
    StorageService? storage,
    DateTime Function() clock = DateTime.now,
  }) : _storage = storage ?? StorageService(),
       _clock = clock;

  static const _maxAge = Duration(days: 7);

  final StorageService _storage;
  final DateTime Function() _clock;
  Map<String, FormDraft> _drafts = {};
  Future<bool>? _lastWrite;

  /// Loads the drafts, leaving out old ones and those whose record was saved
  /// just before the app was closed. Call after the other providers' init.
  Future<void> init({
    required NutritionProvider nutrition,
    required FoodLibraryProvider library,
  }) async {
    await _storage.ensureInitialized();
    final stored = _storage.loadFormDrafts();
    final now = _clock();
    _drafts = {
      for (final draft in stored)
        if (now.difference(draft.updatedAt) <= _maxAge &&
            !isSaved(draft, nutrition, library))
          draft.key: draft,
    };
    if (_drafts.length != stored.length) await _persist();
    notifyListeners();
  }

  /// Whether the record [draft] would create is stored already. Saving such a
  /// draft again would overwrite or duplicate that record.
  static bool isSaved(
    FormDraft draft,
    NutritionProvider nutrition,
    FoodLibraryProvider library,
  ) => switch (draft.kind) {
    DraftKind.meal ||
    DraftKind.mealGroup ||
    DraftKind.recipeMeal ||
    DraftKind.dishMeal => nutrition.hasMeal(draft.newId, day: draft.day!),
    DraftKind.recipe => library.recipes.any((r) => r.id == draft.newId),
    DraftKind.savedFood => library.savedFoods.any((f) => f.id == draft.newId),
    DraftKind.cook => library.dishById(draft.newId) != null,
  };

  FormDraft? operator [](String key) => _drafts[key];

  /// Drafts that would add a meal, newest first. An edit whose meal is gone
  /// (e.g. after restoring a backup) is one of them: nothing else leads to it.
  List<FormDraft> unfinishedMeals(NutritionProvider nutrition) => [
    for (final draft in _drafts.values)
      if (draft.kind.isMeal &&
          !nutrition.hasMeal(draft.newId, day: draft.day!) &&
          (draft.recordId == null ||
              draft.kind == DraftKind.recipeMeal ||
              draft.kind == DraftKind.dishMeal ||
              !nutrition.hasMeal(draft.recordId!, day: draft.day!)))
        draft,
  ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  /// Keeps [state] as the draft of a form. Returns whether it reached the disk.
  Future<bool> save(
    DraftKind kind, {
    DateTime? day,
    String? recordId,
    required String newId,
    required Map<String, dynamic> state,
  }) => put(
    FormDraft(
      kind: kind,
      day: day,
      recordId: recordId,
      newId: newId,
      updatedAt: _clock(),
      state: state,
    ),
  );

  Future<bool> put(FormDraft draft) {
    _drafts[draft.key] = draft;
    return _persistAndNotify();
  }

  Future<void> remove(String key) async {
    if (_drafts.remove(key) != null) await _persistAndNotify();
  }

  /// Whether an unsaved edit of the meal [mealId] of [day] is kept, even if the
  /// meal itself is gone.
  bool hasMealEdit(String mealId, {required DateTime day}) =>
      _mealEditKeys(mealId, day).any(_drafts.containsKey);

  Iterable<String> _mealEditKeys(String mealId, DateTime day) => [
    for (final kind in [DraftKind.meal, DraftKind.mealGroup])
      draftKey(kind, day: day, recordId: mealId),
  ];

  /// Lets the unsaved edit of a meal follow it to another day.
  Future<void> moveMealEdits(
    String mealId, {
    required DateTime from,
    required String newMealId,
    required DateTime to,
  }) async {
    var changed = false;
    for (final key in _mealEditKeys(mealId, from)) {
      final draft = _drafts.remove(key);
      if (draft == null) continue;
      final moved = FormDraft(
        kind: draft.kind,
        day: to,
        recordId: newMealId,
        newId: draft.newId,
        updatedAt: draft.updatedAt,
        state: draft.state,
      );
      _drafts[moved.key] = moved;
      changed = true;
    }
    if (changed) await _persistAndNotify();
  }

  /// Forgets the edit of a meal the user deleted.
  Future<void> removeMealEdits(String mealId, {required DateTime day}) async {
    for (final key in _mealEditKeys(mealId, day)) {
      await remove(key);
    }
  }

  /// Forgets the unsaved meals from a cooked dish the user deleted.
  Future<void> removeDishMeals(String dishId) async {
    final keys = [
      for (final draft in _drafts.values)
        if (draft.kind == DraftKind.dishMeal && draft.recordId == dishId)
          draft.key,
    ];
    for (final key in keys) {
      await remove(key);
    }
  }

  // Listeners hear about it only after the write, so never while the widget
  // tree is locked: a closing form saves its draft at such a moment.
  Future<bool> _persistAndNotify() async {
    final written = await _persist();
    notifyListeners();
    return written;
  }

  /// Writes run one after the other and each takes the newest state, so an
  /// older one can never bring a removed draft back.
  Future<bool> _persist() {
    final write = _writeAfter(_lastWrite);
    _lastWrite = write;
    return write;
  }

  Future<bool> _writeAfter(Future<bool>? previous) async {
    if (previous != null) await previous;
    try {
      return await _storage.saveFormDrafts(_drafts.values);
    } catch (_) {
      return false;
    }
  }
}
