import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show compute, visibleForTesting;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/auto_backup_state.dart';
import '../models/cooked_dish.dart';
import '../models/daily_log.dart';
import '../models/exercise_log.dart';
import '../models/food_category.dart';
import '../models/food_category_sort_preset.dart';
import '../models/form_draft.dart';
import '../models/meal.dart';
import '../models/recipe.dart';
import '../models/saved_food.dart';
import '../models/streak.dart';
import '../models/vessel.dart';
import '../models/weight_log.dart';

/// The backup was written by a newer app version than this one.
class BackupTooNewException implements Exception {
  const BackupTooNewException();
}

/// How the JSON stored under one key is divided into records. Each record is
/// decoded on its own, so a damaged one never takes the others down with it.
enum _Shape { object, list, map, mapOfLists }

/// One JSON section, stored under [key] and called [backupKey] in backups.
class _Section {
  const _Section(this.key, this.backupKey, this.shape, this.decode);

  final String key;
  final String backupKey;
  final _Shape shape;

  /// Decodes one record and throws when it is damaged. [id] is its map key,
  /// or empty when the record has none.
  final Object? Function(String id, dynamic json) decode;
}

/// A record that could not be decoded, kept exactly as it was found.
typedef _Damaged = ({String id, dynamic raw});

/// A copy of the data as it was before a backup was restored.
typedef SafetyCopy = ({File file, DateTime createdAt});

/// A JSON backup ready to be written, and whether it holds anything the user
/// entered.
typedef EncodedBackup = ({Uint8List bytes, bool hasUserRecords});

class StorageService {
  StorageService({this.documentsDirectory = getApplicationDocumentsDirectory});

  /// Where the safety copy is written before a backup is restored.
  final Future<Directory> Function() documentsDirectory;

  static const _backupVersion = 2;

  static final _dailyLogs = _Section(
    'daily_logs',
    'dailyLogs',
    _Shape.map,
    (_, json) => DailyLog.fromJson(json as Map<String, dynamic>),
  );
  static final _weightLogs = _Section(
    'weight_logs',
    'weightLogs',
    _Shape.list,
    (_, json) => WeightLog.fromJson(json as Map<String, dynamic>),
  );
  static final _defaultGoals = _Section(
    'default_goals',
    'defaultGoals',
    _Shape.object,
    (_, json) => DailyGoals.fromJson(json as Map<String, dynamic>),
  );
  // Legacy, migration only.
  static final _favoriteMeals = _Section(
    'favorite_meals',
    'favoriteMeals',
    _Shape.list,
    (_, json) => Meal.fromJson(json as Map<String, dynamic>),
  );
  static final _streakData = _Section(
    'streak_data',
    'streakData',
    _Shape.object,
    (_, json) => StreakData.fromJson(json as Map<String, dynamic>),
  );
  static final _customNutrients = _Section(
    'custom_nutrients',
    'customNutrients',
    _Shape.object,
    (_, json) => List<String>.from(json as List<dynamic>),
  );
  static final _savedFoods = _Section(
    'saved_foods',
    'savedFoods',
    _Shape.list,
    (_, json) => SavedFood.fromJson(json as Map<String, dynamic>),
  );
  static final _foodCategories = _Section(
    'food_categories',
    'foodCategories',
    _Shape.list,
    (_, json) => FoodCategory.fromJson(json as Map<String, dynamic>),
  );
  static final _foodCategorySortPresets = _Section(
    'food_category_sort_presets',
    'foodCategorySortPresets',
    _Shape.list,
    (_, json) {
      final preset = FoodCategorySortPreset.fromJson(
        json as Map<String, dynamic>,
      );
      preset.categoryIds.toList(); // the cast is lazy; force it here
      return preset;
    },
  );
  static final _foodCategorySortSelection = _Section(
    'food_category_sort_selection',
    'foodCategorySortSelection',
    _Shape.object,
    (_, json) =>
        FoodCategorySortSelection.fromJson(json as Map<String, dynamic>),
  );
  static final _recipes = _Section(
    'recipes',
    'recipes',
    _Shape.list,
    (_, json) => Recipe.fromJson(json as Map<String, dynamic>),
  );
  static final _cookedDishes = _Section(
    'cooked_dishes',
    'cookedDishes',
    _Shape.list,
    (_, json) => CookedDish.fromJson(json as Map<String, dynamic>),
  );
  static final _vessels = _Section(
    'vessels',
    'vessels',
    _Shape.list,
    (_, json) => Vessel.fromJson(json as Map<String, dynamic>),
  );
  static final _exerciseLogs = _Section(
    'exercise_logs',
    'exerciseLogs',
    _Shape.mapOfLists,
    (day, json) {
      DateTime.parse(day);
      return ExerciseEntry.fromJson(json as Map<String, dynamic>);
    },
  );
  static final _savedExercises = _Section(
    'saved_exercises',
    'savedExercises',
    _Shape.list,
    (_, json) => SavedExercise.fromJson(json as Map<String, dynamic>),
  );

  static final _sections = [
    _dailyLogs,
    _weightLogs,
    _defaultGoals,
    _favoriteMeals,
    _streakData,
    _customNutrients,
    _savedFoods,
    _foodCategories,
    _foodCategorySortPresets,
    _foodCategorySortSelection,
    _recipes,
    _cookedDishes,
    _vessels,
    _exerciseLogs,
    _savedExercises,
  ];

  /// Backup name → (preferences key, default) of the on/off settings.
  static const _boolSettings = {
    'enableWorkoutTracking': (_enableWorkoutTrackingKey, true),
    'trackProtein': (_trackProteinKey, true),
    'trackCarbs': (_trackCarbsKey, true),
    'trackFat': (_trackFatKey, true),
    'streakRequireCalories': (_streakRequireCaloriesKey, true),
    'streakRequireProtein': (_streakRequireProteinKey, true),
    'streakRequireCarbs': (_streakRequireCarbsKey, false),
    'streakRequireFat': (_streakRequireFatKey, false),
  };

  /// Backup name → preference key, default and accepted range.
  static const _intSettings = {
    'waterGoalMl': (
      _waterGoalMlKey,
      defaultWaterGoalMl,
      minWaterGoalMl,
      maxWaterGoalMl,
    ),
    'waterGlassMl': (
      _waterGlassMlKey,
      defaultWaterGlassMl,
      minWaterGlassMl,
      maxWaterGlassMl,
    ),
  };

  /// Raw copies of damaged records, one JSON string each. Only ever added to.
  static const _corruptRecordsKey = 'corrupt_records';
  static const _corruptRecordsBackupKey = 'corruptRecords';

  late SharedPreferences _prefs;

  /// Call once before any load/save to initialise the SharedPreferences
  /// singleton.  Safe to call multiple times (no-op after first call).
  Future<void> ensureInitialized() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ── Damaged records ───────────────────────────

  int _newlyDamaged = 0;

  /// Number of damaged records first seen since the last call. They were left
  /// out while loading, but their raw form is kept.
  int takeNewlyDamagedCount() {
    final count = _newlyDamaged;
    _newlyDamaged = 0;
    return count;
  }

  /// Divides [json] into the records that decode and those that do not.
  /// Throws when the section as a whole does not have the expected shape.
  static ({dynamic valid, List<_Damaged> damaged}) _split(
    _Section section,
    dynamic json,
  ) {
    final damaged = <_Damaged>[];
    bool decodes(String id, dynamic record, {String? damagedId}) {
      try {
        section.decode(id, record);
        return true;
      } catch (_) {
        damaged.add((id: damagedId ?? id, raw: record));
        return false;
      }
    }

    switch (section.shape) {
      case _Shape.object:
        return (valid: decodes('', json) ? json : null, damaged: damaged);
      case _Shape.list:
        final valid = [
          for (final (i, record) in (json as List<dynamic>).indexed)
            if (decodes('', record, damagedId: '$i')) record,
        ];
        return (valid: valid, damaged: damaged);
      case _Shape.map:
        final valid = {
          for (final e in (json as Map<String, dynamic>).entries)
            if (decodes(e.key, e.value)) e.key: e.value,
        };
        return (valid: valid, damaged: damaged);
      case _Shape.mapOfLists:
        final valid = <String, dynamic>{};
        for (final e in (json as Map<String, dynamic>).entries) {
          final records = e.value;
          if (records is! List<dynamic>) {
            damaged.add((id: e.key, raw: records));
            continue;
          }
          final kept = records.where((r) => decodes(e.key, r)).toList();
          if (kept.isNotEmpty || records.isEmpty) valid[e.key] = kept;
        }
        return (valid: valid, damaged: damaged);
    }
  }

  /// The readable part of [section], or null when nothing is stored. Damaged
  /// records are copied to [_corruptRecordsKey] first: once this returns, the
  /// section may be overwritten without losing anything. Throws when a whole
  /// collection is unreadable.
  Future<dynamic> _read(_Section section) async {
    final raw = _prefs.getString(section.key);
    if (raw == null) return null;
    final dynamic json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      if (section.shape != _Shape.object) rethrow;
      await _keepDamaged(section, [(id: '', raw: raw)]);
      return null;
    }
    final result = _split(section, json);
    if (result.damaged.isNotEmpty) await _keepDamaged(section, result.damaged);
    return result.valid;
  }

  Future<void> _keepDamaged(_Section section, List<_Damaged> records) async {
    final added = await _addCorruptRecords([
      for (final r in records)
        jsonEncode({'key': section.key, 'id': r.id, 'raw': r.raw}),
    ]);
    _newlyDamaged += added;
  }

  /// Appends the [records] that are not kept yet and returns their number.
  Future<int> _addCorruptRecords(List<String> records) async {
    final kept = _prefs.getStringList(_corruptRecordsKey) ?? const [];
    final added = records.toSet().difference(kept.toSet());
    if (added.isEmpty) return 0;
    await _write(_corruptRecordsKey, [...kept, ...added]);
    return added.length;
  }

  /// Writes one value and throws unless it reached the disk.
  Future<void> _write(String key, Object value) => _writeAll({key: value});

  /// Writes several values that belong together, in order. If one of them does
  /// not reach the disk, the old ones are put back before this throws.
  Future<void> _writeAll(Map<String, Object> values) async {
    final before = <String, Object?>{};
    try {
      for (final MapEntry(:key, :value) in values.entries) {
        before[key] = _prefs.get(key);
        if (!await writeValue(key, value)) {
          throw StateError('write_failed: $key');
        }
      }
    } catch (_) {
      for (final MapEntry(:key, :value) in before.entries) {
        await _putBack(key, value);
      }
      rethrow;
    }
  }

  /// SharedPreferences keeps a value in memory even if it could not be
  /// written: it would show up in backups, and Android would write it together
  /// with the next value that succeeds. So the old one is needed there again,
  /// whether or not this reaches the disk either.
  Future<void> _putBack(String key, Object? value) async {
    try {
      await (value == null
          ? _prefs.remove(key)
          : _setValue(key, value is List ? List<String>.from(value) : value));
    } catch (_) {
      // The caller already reports the failed write.
    }
  }

  @visibleForTesting
  Future<bool> writeValue(String key, Object value) => _setValue(key, value);

  Future<bool> _setValue(String key, Object value) => switch (value) {
    final bool v => _prefs.setBool(key, v),
    final int v => _prefs.setInt(key, v),
    final double v => _prefs.setDouble(key, v),
    final String v => _prefs.setString(key, v),
    final List<String> v => _prefs.setStringList(key, v),
    _ => throw ArgumentError.value(value, key),
  };

  // ── Daily logs ────────────────────────────────

  Future<Map<String, DailyLog>> loadDailyLogs() async {
    final map = await _read(_dailyLogs) as Map<String, dynamic>? ?? const {};
    return map.map(
      (k, v) => MapEntry(k, DailyLog.fromJson(v as Map<String, dynamic>)),
    );
  }

  Future<void> saveDailyLogs(Map<String, DailyLog> logs) =>
      _write(_dailyLogs.key, _encodeDays(logs));

  static String _encodeDays(Map<String, DailyLog> logs) =>
      jsonEncode(logs.map((k, v) => MapEntry(k, v.toJson())));

  // ── Weight logs ───────────────────────────────

  Future<List<WeightLog>> loadWeightLogs() async {
    final list = await _read(_weightLogs) as List<dynamic>?;
    return list
            ?.map((e) => WeightLog.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];
  }

  Future<void> saveWeightLogs(List<WeightLog> logs) async {
    await _write(
      _weightLogs.key,
      jsonEncode(logs.map((w) => w.toJson()).toList()),
    );
  }

  // ── Default goals ─────────────────────────────

  Future<DailyGoals> loadDefaultGoals() async {
    final json = await _read(_defaultGoals) as Map<String, dynamic>?;
    return json == null ? DailyGoals.defaultGoals : DailyGoals.fromJson(json);
  }

  /// Stores everything that a change of the goals touches, or nothing.
  Future<void> saveGoals({
    required DailyGoals goals,
    required Map<String, DailyLog> days,
    required int waterGoalMl,
    required int waterGlassMl,
  }) => _writeAll({
    // The largest one first: it is the most likely to fail.
    _dailyLogs.key: _encodeDays(days),
    _defaultGoals.key: jsonEncode(goals.toJson()),
    _waterGoalMlKey: waterGoalMl,
    _waterGlassMlKey: waterGlassMl,
  });

  // ── Favorite meals ────────────────────────────

  Future<List<Meal>> loadFavoriteMeals() async {
    final list = await _read(_favoriteMeals) as List<dynamic>?;
    return list
            ?.map((e) => Meal.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];
  }

  Future<void> saveFavoriteMeals(List<Meal> meals) async {
    await _write(
      _favoriteMeals.key,
      jsonEncode(meals.map((m) => m.toJson()).toList()),
    );
  }

  /// Removes the legacy favorites key after a successful migration to
  /// [saveSavedFoods].
  Future<void> clearLegacyFavorites() async {
    await _prefs.remove(_favoriteMeals.key);
  }

  // ── Saved foods (library) ─────────────────────

  Future<List<SavedFood>> loadSavedFoods() async {
    final list = await _read(_savedFoods) as List<dynamic>?;
    return list
            ?.map((e) => SavedFood.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];
  }

  Future<void> saveSavedFoods(List<SavedFood> foods) async {
    await _write(
      _savedFoods.key,
      jsonEncode(foods.map((f) => f.toJson()).toList()),
    );
  }

  // ── Food categories ───────────────────────────

  /// Returns null when the key has never been written, so the caller can
  /// distinguish "first run, seed defaults" from "user deleted everything".
  Future<List<FoodCategory>?> loadFoodCategories() async {
    final list = await _read(_foodCategories) as List<dynamic>?;
    return list
        ?.map((e) => FoodCategory.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Stores the given parts of the library together, or none of them.
  Future<void> saveLibrary({
    List<SavedFood>? foods,
    List<FoodCategory>? categories,
    List<FoodCategorySortPreset>? presets,
    FoodCategorySortSelection? selection,
  }) => _writeAll({
    if (foods != null)
      _savedFoods.key: jsonEncode([for (final f in foods) f.toJson()]),
    if (categories != null)
      _foodCategories.key: jsonEncode([
        for (final c in categories) c.toJson(),
      ]),
    if (presets != null)
      _foodCategorySortPresets.key: jsonEncode([
        for (final p in presets) p.toJson(),
      ]),
    if (selection != null)
      _foodCategorySortSelection.key: jsonEncode(selection.toJson()),
  });

  Future<void> saveFoodCategories(List<FoodCategory> categories) async {
    await _write(
      _foodCategories.key,
      jsonEncode(categories.map((c) => c.toJson()).toList()),
    );
  }

  Future<List<FoodCategorySortPreset>> loadFoodCategorySortPresets() async {
    final list = await _read(_foodCategorySortPresets) as List<dynamic>?;
    return list
            ?.map(
              (e) => FoodCategorySortPreset.fromJson(e as Map<String, dynamic>),
            )
            .toList() ??
        [];
  }

  Future<FoodCategorySortSelection> loadFoodCategorySortSelection() async {
    final json =
        await _read(_foodCategorySortSelection) as Map<String, dynamic>?;
    return json == null
        ? const FoodCategorySortSelection()
        : FoodCategorySortSelection.fromJson(json);
  }

  Future<void> saveFoodCategorySortSelection(
    FoodCategorySortSelection selection,
  ) async {
    await _write(
      _foodCategorySortSelection.key,
      jsonEncode(selection.toJson()),
    );
  }

  // ── Food picker ───────────────────────────────

  /// Names of the lists the user folded. How a page looks, not a record: like
  /// the drafts it stays out of backups.
  static const _collapsedFoodListsKey = 'collapsed_food_lists';

  List<String> loadCollapsedFoodLists() =>
      _prefs.getStringList(_collapsedFoodListsKey) ?? const [];

  Future<void> saveCollapsedFoodLists(List<String> names) =>
      _write(_collapsedFoodListsKey, names);

  // ── Recipes ───────────────────────────────────

  Future<List<Recipe>> loadRecipes() async {
    final list = await _read(_recipes) as List<dynamic>?;
    return list
            ?.map((e) => Recipe.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];
  }

  Future<void> saveRecipes(List<Recipe> recipes) async {
    await _write(
      _recipes.key,
      jsonEncode(recipes.map((r) => r.toJson()).toList()),
    );
  }

  // ── Cooked dishes and vessels ─────────────────

  Future<List<CookedDish>> loadCookedDishes() async {
    final list = await _read(_cookedDishes) as List<dynamic>? ?? const [];
    return [
      for (final e in list) CookedDish.fromJson(e as Map<String, dynamic>),
    ];
  }

  Future<void> saveCookedDishes(List<CookedDish> dishes) => _write(
    _cookedDishes.key,
    jsonEncode([for (final d in dishes) d.toJson()]),
  );

  Future<List<Vessel>> loadVessels() async {
    final list = await _read(_vessels) as List<dynamic>? ?? const [];
    return [for (final e in list) Vessel.fromJson(e as Map<String, dynamic>)];
  }

  Future<void> saveVessels(List<Vessel> vessels) =>
      _write(_vessels.key, jsonEncode([for (final v in vessels) v.toJson()]));

  // ── Form drafts ───────────────────────────────

  /// Contents of unsaved forms. Not a [_Section]: drafts stay out of backups,
  /// and a damaged one is simply dropped.
  static const _formDraftsKey = 'form_drafts';

  List<FormDraft> loadFormDrafts() {
    final drafts = <FormDraft>[];
    try {
      final raw = _prefs.getString(_formDraftsKey);
      if (raw == null) return drafts;
      for (final json in jsonDecode(raw) as List<dynamic>) {
        try {
          drafts.add(FormDraft.fromJson(json as Map<String, dynamic>));
        } catch (_) {
          // Only this draft is lost.
        }
      }
    } catch (_) {
      // Unreadable as a whole; the next write replaces it.
    }
    return drafts;
  }

  /// Returns whether the drafts reached the disk.
  Future<bool> saveFormDrafts(Iterable<FormDraft> drafts) => writeValue(
    _formDraftsKey,
    jsonEncode(drafts.map((d) => d.toJson()).toList()),
  );

  // ── Exercise logs ─────────────────────────────

  Future<Map<String, List<ExerciseEntry>>> loadExerciseLogs() async {
    final map = await _read(_exerciseLogs) as Map<String, dynamic>? ?? const {};
    return map.map(
      (k, v) => MapEntry(
        k,
        (v as List<dynamic>)
            .map((e) => ExerciseEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
      ),
    );
  }

  Future<void> saveExerciseLogs(Map<String, List<ExerciseEntry>> logs) async {
    await _write(
      _exerciseLogs.key,
      jsonEncode(
        logs.map((k, v) => MapEntry(k, v.map((e) => e.toJson()).toList())),
      ),
    );
  }

  // ── Saved exercises (templates) ───────────────

  Future<List<SavedExercise>> loadSavedExercises() async {
    final list = await _read(_savedExercises) as List<dynamic>?;
    return list
            ?.map((e) => SavedExercise.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];
  }

  Future<void> saveSavedExercises(List<SavedExercise> exercises) async {
    await _write(
      _savedExercises.key,
      jsonEncode(exercises.map((e) => e.toJson()).toList()),
    );
  }

  // ── Streak data ───────────────────────────────

  Future<StreakData> loadStreakData() async {
    final json = await _read(_streakData) as Map<String, dynamic>?;
    return json == null ? const StreakData() : StreakData.fromJson(json);
  }

  Future<void> saveStreakData(StreakData data) async {
    await _write(_streakData.key, jsonEncode(data.toJson()));
  }

  // ── App settings ──────────────────────────────

  static const _enableWorkoutTrackingKey = 'enable_workout_tracking';

  Future<bool> loadEnableWorkoutTracking() async =>
      _prefs.getBool(_enableWorkoutTrackingKey) ?? true;

  Future<void> saveEnableWorkoutTracking(bool value) async =>
      _write(_enableWorkoutTrackingKey, value);

  // ── Water ─────────────────────────────────────

  static const _waterGoalMlKey = 'water_goal_ml';
  static const _waterGlassMlKey = 'water_glass_ml';

  int loadWaterGoalMl() => _prefs.getInt(_waterGoalMlKey) ?? defaultWaterGoalMl;

  int loadWaterGlassMl() =>
      _prefs.getInt(_waterGlassMlKey) ?? defaultWaterGlassMl;

  // ── Macro tracking ────────────────────────────

  static const _trackProteinKey = 'track_protein';
  static const _trackCarbsKey = 'track_carbs';
  static const _trackFatKey = 'track_fat';

  Future<bool> loadTrackProtein() async =>
      _prefs.getBool(_trackProteinKey) ?? true;
  Future<void> saveTrackProtein(bool v) async =>
      _write(_trackProteinKey, v);

  Future<bool> loadTrackCarbs() async => _prefs.getBool(_trackCarbsKey) ?? true;
  Future<void> saveTrackCarbs(bool v) async =>
      _write(_trackCarbsKey, v);

  Future<bool> loadTrackFat() async => _prefs.getBool(_trackFatKey) ?? true;
  Future<void> saveTrackFat(bool v) async => _write(_trackFatKey, v);

  // ── Custom nutrients ──────────────────────────

  Future<List<String>> loadCustomNutrients() async {
    final json = await _read(_customNutrients) as List<dynamic>?;
    return json == null ? [] : List<String>.from(json);
  }

  Future<void> saveCustomNutrients(List<String> nutrients) async =>
      _write(_customNutrients.key, jsonEncode(nutrients));

  // ── Streak rules ──────────────────────────────

  static const _streakRequireCaloriesKey = 'streak_require_calories';
  static const _streakRequireProteinKey = 'streak_require_protein';
  static const _streakRequireCarbsKey = 'streak_require_carbs';
  static const _streakRequireFatKey = 'streak_require_fat';

  Future<bool> loadStreakRequireCalories() async =>
      _prefs.getBool(_streakRequireCaloriesKey) ?? true;
  Future<void> saveStreakRequireCalories(bool v) async =>
      _write(_streakRequireCaloriesKey, v);

  Future<bool> loadStreakRequireProtein() async =>
      _prefs.getBool(_streakRequireProteinKey) ?? true;
  Future<void> saveStreakRequireProtein(bool v) async =>
      _write(_streakRequireProteinKey, v);

  Future<bool> loadStreakRequireCarbs() async =>
      _prefs.getBool(_streakRequireCarbsKey) ?? false;
  Future<void> saveStreakRequireCarbs(bool v) async =>
      _write(_streakRequireCarbsKey, v);

  Future<bool> loadStreakRequireFat() async =>
      _prefs.getBool(_streakRequireFatKey) ?? false;
  Future<void> saveStreakRequireFat(bool v) async =>
      _write(_streakRequireFatKey, v);

  // ── Streak threshold ──────────────────────────

  static const _streakThresholdKey = 'streak_threshold';

  Future<double> loadStreakThreshold() async =>
      _prefs.getDouble(_streakThresholdKey) ?? 0.90;
  Future<void> saveStreakThreshold(double v) async =>
      _write(_streakThresholdKey, v);

  // ── JSON backup / restore ─────────────────────

  /// Collects all persisted data into a structured Map.
  /// Returns a plain-Dart object tree safe for JSON encoding. Damaged records
  /// go into a section of their own, so the backup itself can be restored.
  Map<String, dynamic> buildBackupMap() => _backupMapOf(_storedValues());

  Map<String, Object?> _storedValues() => {
    for (final key in _prefs.getKeys()) key: _prefs.get(key),
  };

  /// Static, so that it can also run outside the UI isolate.
  static Map<String, dynamic> _backupMapOf(Map<String, Object?> stored) {
    final corrupt = [...?stored[_corruptRecordsKey] as List<Object?>?];
    final sections = <String, dynamic>{};
    for (final section in _sections) {
      final raw = stored[section.key] as String?;
      if (raw == null) continue;
      final dynamic json;
      try {
        json = jsonDecode(raw);
      } on FormatException {
        if (section.shape != _Shape.object) rethrow;
        continue; // kept raw since it was loaded
      }
      final valid = _split(section, json).valid;
      if (valid != null) sections[section.backupKey] = valid;
    }
    return {
      'version': _backupVersion,
      'exportDate': DateTime.now().toIso8601String(),
      ...sections,
      if (corrupt.isNotEmpty)
        _corruptRecordsBackupKey: [
          for (final record in corrupt) jsonDecode(record! as String),
        ],
      for (final MapEntry(key: name, value: (key, fallback))
          in _boolSettings.entries)
        name: stored[key] as bool? ?? fallback,
      for (final MapEntry(key: name, value: (key, fallback, _, _))
          in _intSettings.entries)
        name: stored[key] as int? ?? fallback,
      'streakThreshold': stored[_streakThresholdKey] as double? ?? 0.90,
    };
  }

  static String _prettyJson(Map<String, dynamic> data) =>
      const JsonEncoder.withIndent('  ').convert(data);

  // ── Automatic backup ──────────────────────────

  /// Folder and last result of the automatic backup. Like the drafts it is
  /// neither backed up nor restored: it belongs to this phone.
  static const _autoBackupKey = 'auto_backup';

  AutoBackupState loadAutoBackupState() {
    try {
      final raw = _prefs.getString(_autoBackupKey);
      if (raw == null) return const AutoBackupState();
      return AutoBackupState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AutoBackupState();
    }
  }

  Future<void> saveAutoBackupState(AutoBackupState state) =>
      _write(_autoBackupKey, jsonEncode(state.toJson()));

  /// True while a restore is writing, and for the rest of the session if a
  /// failed one could not be undone: the stored data may then be a mixture.
  bool get isRestoring => _isRestoring;
  bool _isRestoring = false;

  /// The same content as [exportDataAsJson]. The stored values are captured at
  /// once; decoding and encoding them happens outside the UI isolate.
  Future<EncodedBackup> encodeBackup() =>
      compute(encodeStoredValues, _storedValues());

  @visibleForTesting
  static EncodedBackup encodeStoredValues(Map<String, Object?> stored) {
    final map = _backupMapOf(stored);
    return (
      bytes: utf8.encode(_prettyJson(map)),
      hasUserRecords: _hasUserRecords(map),
    );
  }

  /// Settings, goals and the default categories do not count.
  static bool _hasUserRecords(Map<String, dynamic> backup) {
    bool filled(_Section section) =>
        (backup[section.backupKey] as List<dynamic>? ?? const []).isNotEmpty;
    final days = backup[_dailyLogs.backupKey] as Map<String, dynamic>?;
    final workouts = backup[_exerciseLogs.backupKey] as Map<String, dynamic>?;
    return filled(_weightLogs) ||
        filled(_savedFoods) ||
        filled(_favoriteMeals) ||
        filled(_recipes) ||
        filled(_cookedDishes) ||
        filled(_vessels) ||
        filled(_savedExercises) ||
        backup.containsKey(_corruptRecordsBackupKey) ||
        (workouts?.values.any((e) => (e as List<dynamic>).isNotEmpty) ??
            false) ||
        (days?.values.any((json) {
              final day = DailyLog.fromJson(json as Map<String, dynamic>);
              return day.meals.isNotEmpty ||
                  day.isCheatDay ||
                  day.waterIntake > 0 ||
                  day.workoutType != WorkoutType.none;
            }) ??
            false);
  }

  /// Opens the share sheet for a backup read from the backup folder.
  Future<void> shareBackupFile(String name, Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([
      XFile(file.path, mimeType: 'application/json'),
    ], subject: 'Besin Backup');
  }

  /// Throws a [FormatException] unless every known part of [data] can be read
  /// back by this app version.
  static void _validateBackup(Map<String, dynamic> data) {
    for (final section in _sections) {
      if (!data.containsKey(section.backupKey)) continue;
      final List<_Damaged> damaged;
      try {
        damaged = _split(section, data[section.backupKey]).damaged;
      } catch (_) {
        throw FormatException('damaged_section: ${section.backupKey}');
      }
      if (damaged.isNotEmpty) {
        throw FormatException('damaged_section: ${section.backupKey}');
      }
    }
    for (final name in _boolSettings.keys) {
      if (data.containsKey(name) && data[name] is! bool) {
        throw FormatException('damaged_setting: $name');
      }
    }
    for (final MapEntry(key: name, value: (_, _, min, max))
        in _intSettings.entries) {
      if (!data.containsKey(name)) continue; // older than the setting
      final value = data[name];
      if (value is! int || value < min || value > max) {
        throw FormatException('damaged_setting: $name');
      }
    }
    if (data.containsKey('streakThreshold')) {
      final threshold = data['streakThreshold'];
      // The settings slider cannot show anything outside this range.
      if (threshold is! num || threshold < 0.5 || threshold > 1) {
        throw const FormatException('damaged_setting: streakThreshold');
      }
    }
    if (data.containsKey(_corruptRecordsBackupKey) &&
        data[_corruptRecordsBackupKey] is! List<dynamic>) {
      throw const FormatException('damaged_section: corruptRecords');
    }
  }

  /// Writes the contents of [data] (as produced by [buildBackupMap]) back into
  /// SharedPreferences, overwriting any existing values. Sections missing from
  /// [data] stay as they are. Throws as soon as a write fails.
  Future<void> applyBackupMap(Map<String, dynamic> data) async {
    for (final section in _sections) {
      if (data.containsKey(section.backupKey)) {
        await _write(section.key, jsonEncode(data[section.backupKey]));
      }
    }
    for (final MapEntry(key: name, value: (key, _)) in _boolSettings.entries) {
      if (data[name] case final bool value) await _write(key, value);
    }
    for (final MapEntry(key: name, value: (key, _, _, _))
        in _intSettings.entries) {
      if (data[name] case final int value) await _write(key, value);
    }
    if (data['streakThreshold'] case final num value) {
      await _write(_streakThresholdKey, value.toDouble());
    }
    if (data[_corruptRecordsBackupKey] case final List<dynamic> records) {
      await _addCorruptRecords(records.map(jsonEncode).toList());
    }
  }

  /// Restores the backup in [jsonString]. The whole file is checked and the
  /// current data copied to the documents folder before anything is written;
  /// if a write then fails, the previous values are put back.
  ///
  /// Throws [FormatException] when the file is not a readable backup and
  /// [BackupTooNewException] when a newer app version wrote it. The providers
  /// still hold the old data afterwards, so call `restoreBackup` instead of
  /// using this directly.
  ///
  /// Returns the safety copy that was made.
  Future<File> importDataFromJson(String jsonString) async {
    dynamic decoded;
    try {
      decoded = jsonDecode(jsonString);
    } catch (_) {
      throw const FormatException('invalid_json');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('not_an_object');
    }
    final version = decoded['version'];
    if (version is! int || version < 1) {
      throw const FormatException('missing_version');
    }
    if (version > _backupVersion) throw const BackupTooNewException();
    _validateBackup(decoded);

    final safetyCopy = await _writeSafetyCopy();
    final before = {
      for (final key in _prefs.getKeys())
        if (key != _autoBackupKey) key: _prefs.get(key)!,
    };
    _isRestoring = true;
    try {
      await applyBackupMap(decoded);
    } catch (error) {
      await _rollBack(before, safetyCopy);
      _isRestoring = false;
      rethrow;
    }
    _isRestoring = false;
    return safetyCopy;
  }

  // ── Safety copies ─────────────────────────────

  static const _keptSafetyCopies = 3;

  /// Only files with exactly this kind of name are ever listed or deleted.
  static final _safetyCopyName = RegExp(
    r'^besin_before_restore_(\d{8})_(\d{6})(?:_(\d+))?\.json$',
  );

  Future<File> _writeSafetyCopy() async {
    // Restoring leaves sections missing from a backup alone, so the copy also
    // names the empty ones. Otherwise going back to it would keep records that
    // came with the restored backup.
    final json = jsonEncode({
      for (final section in [_dailyLogs, _exerciseLogs])
        section.backupKey: const <String, dynamic>{},
      for (final section in [
        _weightLogs,
        _customNutrients,
        _savedFoods,
        _foodCategorySortPresets,
        _recipes,
        _cookedDishes,
        _vessels,
        _savedExercises,
      ])
        section.backupKey: const <dynamic>[],
      _defaultGoals.backupKey: DailyGoals.defaultGoals.toJson(),
      _streakData.backupKey: const StreakData().toJson(),
      _foodCategorySortSelection.backupKey: const FoodCategorySortSelection()
          .toJson(),
      ...buildBackupMap(),
    });
    final dir = await documentsDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final name = '${dir.path}/besin_before_restore_$stamp';
    var file = File('$name.json');
    for (var i = 2; await file.exists(); i++) {
      file = File('${name}_$i.json');
    }
    return file.writeAsString(json, flush: true);
  }

  /// The safety copies in the documents folder, newest first.
  Future<List<SafetyCopy>> listSafetyCopies() async {
    final dir = await documentsDirectory();
    final found = <(SafetyCopy, int)>[];
    await for (final entry in dir.list(followLinks: false)) {
      if (entry is! File) continue;
      final match = _safetyCopyName.firstMatch(entry.uri.pathSegments.last);
      if (match == null) continue;
      final copy = (
        file: entry,
        createdAt: DateTime.parse('${match[1]}T${match[2]}'),
      );
      found.add((copy, int.parse(match[3] ?? '1')));
    }
    found.sort((a, b) {
      final byTime = b.$1.createdAt.compareTo(a.$1.createdAt);
      return byTime != 0 ? byTime : b.$2.compareTo(a.$2);
    });
    return [for (final (copy, _) in found) copy];
  }

  /// Deletes all but the newest copies. [latest], the one just made, always
  /// stays, even if the phone's clock has been set back since the others.
  Future<void> deleteOldSafetyCopies(File latest) async {
    final latestName = latest.uri.pathSegments.last;
    final others = (await listSafetyCopies()).where(
      (copy) => copy.file.uri.pathSegments.last != latestName,
    );
    for (final copy in others.skip(_keptSafetyCopies - 1)) {
      await copy.file.delete();
    }
  }

  Future<void> shareSafetyCopy(SafetyCopy copy) => Share.shareXFiles([
    XFile(copy.file.path, mimeType: 'application/json'),
  ], subject: 'Besin Backup');

  /// Puts every value in [before] back and removes keys that were not there.
  Future<void> _rollBack(Map<String, Object> before, File safetyCopy) async {
    var complete = true;
    Future<void> attempt(Future<bool> Function() write) async {
      try {
        if (!await write()) complete = false;
      } catch (_) {
        complete = false;
      }
    }

    for (final MapEntry(:key, :value) in before.entries) {
      final previous = value is List ? List<String>.from(value) : value;
      await attempt(() => writeValue(key, previous));
    }
    // An automatic backup that ends meanwhile keeps its own result.
    final untouched = {...before.keys, _autoBackupKey};
    for (final key in _prefs.getKeys().difference(untouched)) {
      await attempt(() => _prefs.remove(key));
    }
    if (!complete) {
      throw StateError('rollback_incomplete, copy: ${safetyCopy.path}');
    }
  }

  /// Shares everything stored on the device exactly as it is, without decoding
  /// it. Works when the data is too damaged for a normal backup.
  Future<void> exportRawData() async {
    await ensureInitialized();
    await _shareJson(buildRawDump(), 'besin_raw_data', 'Besin Raw Data');
  }

  @visibleForTesting
  Map<String, dynamic> buildRawDump() => {
    'exportDate': DateTime.now().toIso8601String(),
    'rawPreferences': {
      for (final key in _prefs.getKeys()) key: _prefs.get(key),
    },
  };

  /// Serialises all data to a pretty-printed JSON file and opens the system
  /// share sheet so the user can save or send it.
  Future<void> exportDataAsJson() =>
      _shareJson(buildBackupMap(), 'besin_backup', 'Besin Backup');

  Future<void> _shareJson(
    Map<String, dynamic> data,
    String fileName,
    String subject,
  ) async {
    final json = _prettyJson(data);
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final file = File('${dir.path}/${fileName}_$stamp.json');
    await file.writeAsString(json, encoding: utf8);
    await Share.shareXFiles([
      XFile(file.path, mimeType: 'application/json'),
    ], subject: subject);
  }
}
