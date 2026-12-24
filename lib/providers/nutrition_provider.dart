import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/daily_log.dart';
import '../models/meal.dart';
import '../models/streak.dart';
import '../models/weight_log.dart';
import '../services/storage_service.dart';
import '../utils/days.dart';

/// A meal after [NutritionProvider.moveMeal], and what is needed to undo it.
typedef MovedMeal = ({String oldId, int oldIndex, Meal meal});

class NutritionProvider extends ChangeNotifier {
  final StorageService _storage;
  final DateTime Function() _clock;

  NutritionProvider({
    StorageService? storage,
    DateTime Function() clock = DateTime.now,
  })  : _storage = storage ?? StorageService(),
        _clock = clock {
    _currentDay = _today();
    _selectedDate = _currentDay;
  }

  Map<String, DailyLog> _dailyLogs = {};
  List<WeightLog> _weightLogs = [];
  DailyGoals _defaultGoals = DailyGoals.defaultGoals;
  StreakData _streakData = const StreakData();
  late DateTime _selectedDate;

  /// The day that counted as "today" at the last [refreshToday].
  late DateTime _currentDay;
  bool _isLoading = true;
  bool _enableWorkoutTracking = true;
  bool _trackProtein = true;
  bool _trackCarbs = true;
  bool _trackFat = true;
  List<String> _customNutrients = [];
  bool _streakRequireCalories = true;
  bool _streakRequireProtein = true;
  bool _streakRequireCarbs = false;
  bool _streakRequireFat = false;
  double _streakThreshold = 0.90;
  int _waterGoalMl = defaultWaterGoalMl;
  int _waterGlassMl = defaultWaterGlassMl;

  // ── Getters ───────────────────────────────────

  bool get isLoading => _isLoading;
  DateTime get now => _clock();
  DateTime get today => _today();
  DateTime get selectedDate => _selectedDate;
  DailyGoals get defaultGoals => _defaultGoals;
  StreakData get streakData => _streakData;
  bool get enableWorkoutTracking => _enableWorkoutTracking;
  bool get trackProtein => _trackProtein;
  bool get trackCarbs => _trackCarbs;
  bool get trackFat => _trackFat;
  List<String> get customNutrients => List.unmodifiable(_customNutrients);
  bool get streakRequireCalories => _streakRequireCalories;
  bool get streakRequireProtein => _streakRequireProtein;
  bool get streakRequireCarbs => _streakRequireCarbs;
  bool get streakRequireFat => _streakRequireFat;
  double get streakThreshold => _streakThreshold;
  int get waterGoalMl => _waterGoalMl;

  /// What one tap on the water card adds.
  int get waterGlassMl => _waterGlassMl;
  List<WeightLog> get weightLogs => List.unmodifiable(_weightLogs);
  List<DailyLog> get allDailyLogs {
    final list = _dailyLogs.values.toList();
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  DailyLog get currentDailyLog => dailyLogOf(_selectedDate);

  /// The record of [day], or an empty one with the default goals.
  DailyLog dailyLogOf(DateTime day) =>
      _dailyLogs[dateKey(day)] ??
      DailyLog(date: day, meals: const [], goals: _defaultGoals);

  bool get todayGoalsMet {
    final todayKey = dateKey(_today());
    final log = _dailyLogs[todayKey];
    return log != null && isDaySuccessful(log);
  }

  // ── Init ──────────────────────────────────────

  DateTime _today() {
    final now = _clock();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> init() async {
    await _storage.ensureInitialized();
    _dailyLogs = await _storage.loadDailyLogs();
    _weightLogs = await _storage.loadWeightLogs();
    _defaultGoals = await _storage.loadDefaultGoals();
    _streakData = await _storage.loadStreakData();
    _enableWorkoutTracking = await _storage.loadEnableWorkoutTracking();
    _trackProtein = await _storage.loadTrackProtein();
    _trackCarbs = await _storage.loadTrackCarbs();
    _trackFat = await _storage.loadTrackFat();
    _customNutrients = await _storage.loadCustomNutrients();
    _streakRequireCalories = await _storage.loadStreakRequireCalories();
    _streakRequireProtein = await _storage.loadStreakRequireProtein();
    _streakRequireCarbs = await _storage.loadStreakRequireCarbs();
    _streakRequireFat = await _storage.loadStreakRequireFat();
    _streakThreshold = await _storage.loadStreakThreshold();
    _waterGoalMl = _storage.loadWaterGoalMl();
    _waterGlassMl = _storage.loadWaterGlassMl();
    _recalculateStreak();
    _isLoading = false;
    notifyListeners();
  }

  // ── Date selection ────────────────────────────

  void selectDate(DateTime date) {
    _selectedDate = DateTime(date.year, date.month, date.day);
    notifyListeners();
  }

  /// Moves on to the new day if the date has changed since the last check. The
  /// selection follows only when it was on the old "today"; a day the user
  /// picked on purpose stays selected.
  Future<void> refreshToday() async {
    final today = _today();
    if (today == _currentDay) return;
    if (_selectedDate == _currentDay) _selectedDate = today;
    _currentDay = today;
    _recalculateStreak();
    notifyListeners();
    await _storage.saveStreakData(_streakData);
  }

  // ── Meal CRUD ─────────────────────────────────
  //
  // Forms pass the [day] they were opened on: the selected date can move on at
  // midnight while a form is still open. Without it the selected date is used.

  //
  // They throw, with nothing changed, when the meal cannot be written to disk.

  bool hasMeal(String mealId, {required DateTime day}) =>
      dailyLogOf(day).meals.any((m) => m.id == mealId);

  /// A meal with the same id is replaced: saving a form twice adds one meal.
  Future<void> addMeal(Meal meal, {DateTime? day}) async {
    final date = day ?? _selectedDate;
    if (hasMeal(meal.id, day: date)) return updateMeal(meal, day: date);
    final log = dailyLogOf(date);
    await _saveMeals(dateKey(date), log, [...log.meals, meal]);
  }

  /// Adds a copy of [meal] to [day] and returns it.
  Future<Meal> copyMeal(Meal meal, {required DateTime day}) async {
    final copy = meal.duplicate(
      // Two copies made at the same moment must not replace each other.
      id: _newMealId((id) => hasMeal(id, day: day)),
      timestamp: DateTime.now(),
    );
    await addMeal(copy, day: day);
    return copy;
  }

  /// An id for which [isTaken] is false.
  static String _newMealId(bool Function(String id) isTaken) {
    var id = DateTime.now().microsecondsSinceEpoch;
    while (isTaken('$id')) {
      id++;
    }
    return '$id';
  }

  /// Moves a meal to the day [to], writing both days at once: whatever goes
  /// wrong, the meal is on exactly one of them. Returns where it was and what
  /// it is now, or null when there is nothing to move.
  ///
  /// It gets a new id if [to] already has a meal with that id or [isIdTaken]
  /// says so. To take a move back, pass its result as [undoing]: the meal then
  /// also gets its old id and place in the list again.
  Future<MovedMeal?> moveMeal(
    String mealId, {
    required DateTime from,
    required DateTime to,
    bool Function(String id)? isIdTaken,
    MovedMeal? undoing,
  }) async {
    final source = dailyLogOf(from);
    final index = source.meals.indexWhere((m) => m.id == mealId);
    if (index < 0 || dateKey(from) == dateKey(to)) return null;

    bool isTaken(String id) =>
        hasMeal(id, day: to) || (isIdTaken?.call(id) ?? false);
    final meal = source.meals[index];
    final wanted = undoing?.oldId ?? meal.id;
    final id = isTaken(wanted) ? _newMealId(isTaken) : wanted;
    final moved = id == meal.id
        ? meal
        : meal.duplicate(id: id, timestamp: meal.timestamp);

    final target = dailyLogOf(to);
    final place = undoing?.oldIndex ?? target.meals.length;
    await _saveDays({
      dateKey(from): source.copyWith(
        meals: [
          for (final m in source.meals)
            if (m.id != mealId) m,
        ],
      ),
      dateKey(to): target.copyWith(
        meals: [...target.meals]
          ..insert(min(place, target.meals.length), moved),
      ),
    });
    return (oldId: mealId, oldIndex: index, meal: moved);
  }

  Future<void> _saveMeals(String key, DailyLog log, List<Meal> meals) =>
      _saveDays({key: log.copyWith(meals: meals)});

  /// Stores [days] in one write, or changes nothing and throws.
  Future<void> _saveDays(Map<String, DailyLog> days) async {
    final before = {for (final key in days.keys) key: _dailyLogs[key]};
    _dailyLogs.addAll(days);
    try {
      await _storage.saveDailyLogs(_dailyLogs);
    } catch (_) {
      // All or none: putting back one day of a move could double the meal.
      if (days.entries.every((e) => identical(_dailyLogs[e.key], e.value))) {
        for (final MapEntry(:key, value: old) in before.entries) {
          old == null ? _dailyLogs.remove(key) : _dailyLogs[key] = old;
        }
      }
      rethrow;
    }
    await _persistStreak();
    notifyListeners();
  }

  Future<void> updateMeal(Meal updated, {DateTime? day}) async {
    final key = dateKey(day ?? _selectedDate);
    final log = _dailyLogs[key];
    if (log == null) return;
    await _saveMeals(key, log, [
      for (final m in log.meals) m.id == updated.id ? updated : m,
    ]);
  }

  Future<void> deleteMeal(String mealId, {DateTime? day}) async {
    final key = dateKey(day ?? _selectedDate);
    final log = _dailyLogs[key];
    if (log == null) return;
    await _saveMeals(key, log, [
      for (final m in log.meals)
        if (m.id != mealId) m,
    ]);
  }

  // ── Goals ─────────────────────────────────────

  /// Changes the goals from today on. Every logged day carries its own copy of
  /// the goals; past days keep theirs.
  Future<void> updateDefaultGoals(DailyGoals goals) async {
    _defaultGoals = goals;
    await _storage.saveDefaultGoals(goals);
    final todayKey = dateKey(_today());
    final affected = _dailyLogs.keys
        .where((key) => key.compareTo(todayKey) >= 0)
        .toList();
    if (affected.isNotEmpty) {
      for (final key in affected) {
        _dailyLogs[key] = _dailyLogs[key]!.copyWith(goals: goals);
      }
      await _storage.saveDailyLogs(_dailyLogs);
    }
    await _persistStreak();
    notifyListeners();
  }

  /// Throws, with nothing changed on screen, when it cannot be written.
  Future<void> updateWaterSettings({
    required int goalMl,
    required int glassMl,
  }) async {
    if (goalMl != _waterGoalMl) {
      await _storage.saveWaterGoalMl(goalMl);
      _waterGoalMl = goalMl;
    }
    if (glassMl != _waterGlassMl) {
      await _storage.saveWaterGlassMl(glassMl);
      _waterGlassMl = glassMl;
    }
    notifyListeners();
  }

  Future<void> setEnableWorkoutTracking(bool value) async {
    _enableWorkoutTracking = value;
    await _storage.saveEnableWorkoutTracking(value);
    notifyListeners();
  }

  Future<void> setTrackProtein(bool v) async {
    _trackProtein = v;
    await _storage.saveTrackProtein(v);
    notifyListeners();
  }

  Future<void> setTrackCarbs(bool v) async {
    _trackCarbs = v;
    await _storage.saveTrackCarbs(v);
    notifyListeners();
  }

  Future<void> setTrackFat(bool v) async {
    _trackFat = v;
    await _storage.saveTrackFat(v);
    notifyListeners();
  }

  Future<void> addCustomNutrient(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || _customNutrients.contains(trimmed)) return;
    _customNutrients = [..._customNutrients, trimmed];
    await _storage.saveCustomNutrients(_customNutrients);
    notifyListeners();
  }

  Future<void> removeCustomNutrient(String name) async {
    _customNutrients = _customNutrients.where((n) => n != name).toList();
    await _storage.saveCustomNutrients(_customNutrients);
    notifyListeners();
  }

  // ── Streak rules ──────────────────────────────

  Future<void> setStreakRequireCalories(bool v) async {
    _streakRequireCalories = v;
    await _storage.saveStreakRequireCalories(v);
    await _persistStreak();
    notifyListeners();
  }

  Future<void> setStreakRequireProtein(bool v) async {
    _streakRequireProtein = v;
    await _storage.saveStreakRequireProtein(v);
    await _persistStreak();
    notifyListeners();
  }

  Future<void> setStreakRequireCarbs(bool v) async {
    _streakRequireCarbs = v;
    await _storage.saveStreakRequireCarbs(v);
    await _persistStreak();
    notifyListeners();
  }

  Future<void> setStreakRequireFat(bool v) async {
    _streakRequireFat = v;
    await _storage.saveStreakRequireFat(v);
    await _persistStreak();
    notifyListeners();
  }

  Future<void> updateStreakThreshold(double value) async {
    _streakThreshold = value.clamp(0.50, 1.00);
    await _storage.saveStreakThreshold(_streakThreshold);
    await _persistStreak();
    notifyListeners();
  }

  // ── JSON backup / restore ─────────────────────

  Future<void> exportBackup() => _storage.exportDataAsJson();

  /// Writes the backup to storage only; see `restoreBackup`, which also
  /// reloads the providers. Returns the safety copy of the previous data.
  Future<File> importBackup(String jsonString) =>
      _storage.importDataFromJson(jsonString);

  Future<List<SafetyCopy>> listSafetyCopies() => _storage.listSafetyCopies();

  Future<void> shareSafetyCopy(SafetyCopy copy) =>
      _storage.shareSafetyCopy(copy);

  Future<void> deleteOldSafetyCopies(File latest) =>
      _storage.deleteOldSafetyCopies(latest);

  // ── Weight ────────────────────────────────────

  Future<void> addOrUpdateWeight(double weightKg) =>
      saveWeight(weightKg, day: _today());

  /// Stores the weight of [day]; a day has at most one. [replacing] is the day
  /// the record was on before, when an edit moves it.
  Future<void> saveWeight(
    double weightKg, {
    required DateTime day,
    DateTime? replacing,
  }) async {
    final date = DateTime(day.year, day.month, day.day);
    final replaced = {dateKey(date), if (replacing != null) dateKey(replacing)};
    _weightLogs = [
      for (final w in _weightLogs)
        if (!replaced.contains(dateKey(w.date))) w,
      WeightLog(date: date, weightKg: weightKg),
    ]..sort((a, b) => a.date.compareTo(b.date));
    await _storage.saveWeightLogs(_weightLogs);
    notifyListeners();
  }

  Future<void> deleteWeight(DateTime day) async {
    final key = dateKey(day);
    _weightLogs = _weightLogs.where((w) => dateKey(w.date) != key).toList();
    await _storage.saveWeightLogs(_weightLogs);
    notifyListeners();
  }

  // ── Workout type ──────────────────────────────

  Future<void> updateWorkoutType(WorkoutType type) async {
    final key = dateKey(_selectedDate);
    final log = _dailyLogs[key] ??
        DailyLog(date: _selectedDate, meals: const [], goals: _defaultGoals);
    _dailyLogs[key] = log.copyWith(workoutType: type);
    await _storage.saveDailyLogs(_dailyLogs);
    notifyListeners();
  }

  Future<void> addWater(int ml) async {
    final key = dateKey(_selectedDate);
    final log = _dailyLogs[key] ??
        DailyLog(date: _selectedDate, meals: const [], goals: _defaultGoals);
    final newIntake = (log.waterIntake + ml).clamp(0, 10000);
    _dailyLogs[key] = log.copyWith(waterIntake: newIntake);
    await _storage.saveDailyLogs(_dailyLogs);
    notifyListeners();
  }

  Future<void> updateCheatDay(bool isCheat) async {
    final key = dateKey(_selectedDate);
    final log = _dailyLogs[key] ??
        DailyLog(date: _selectedDate, meals: const [], goals: _defaultGoals);
    _dailyLogs[key] = log.copyWith(isCheatDay: isCheat);
    await _storage.saveDailyLogs(_dailyLogs);
    await _persistStreak();
    notifyListeners();
  }

  // Returns logs for the last [days] days grouped by workout type,
  // excluding days with WorkoutType.none or no meals.
  Map<WorkoutType, List<DailyLog>> getLogsByWorkoutType(int days) {
    final result = <WorkoutType, List<DailyLog>>{};
    for (final log in getRecentLogs(days)) {
      if (log.workoutType == WorkoutType.none || log.meals.isEmpty) continue;
      if (log.isCheatDay) continue;
      result.putIfAbsent(log.workoutType, () => []).add(log);
    }
    return result;
  }

  // ── Chart helpers ─────────────────────────────

  List<DailyLog> getRecentLogs(int days) {
    final now = _today();
    return List.generate(days, (i) {
      final date = addDays(now, i - days + 1);
      return _dailyLogs[dateKey(date)] ??
          DailyLog(date: date, meals: const [], goals: _defaultGoals);
    });
  }

  /// Like [getRecentLogs] but omits cheat days entirely (no placeholder bar).
  List<DailyLog> getChartLogs(int days) =>
      getRecentLogs(days).where((log) => !log.isCheatDay).toList();

  // ── Streak logic ──────────────────────────────

  /// Whether [log] counts for the streak under the current rules.
  bool isDaySuccessful(DailyLog log) {
    if (log.isCheatDay) return true;
    if (log.meals.isEmpty) return false;
    final g = log.goals;
    if (_streakRequireCalories && log.totalCalories < g.calories * _streakThreshold) {
      return false;
    }
    if (_streakRequireProtein && log.totalProtein < g.protein * _streakThreshold) {
      return false;
    }
    if (_streakRequireCarbs && log.totalCarbs < g.carbs * _streakThreshold) {
      return false;
    }
    if (_streakRequireFat && log.totalFat < g.fat * _streakThreshold) {
      return false;
    }
    return true;
  }

  void _recalculateStreak() {
    final today = _today();
    int streak = 0;

    // Today is "in progress": count it only if it's already successful.
    // A pending/empty today must never break a streak built on prior days.
    final todayLog = _dailyLogs[dateKey(today)];
    if (todayLog != null && isDaySuccessful(todayLog)) {
      streak = 1;
    }

    // Scan consecutive successful days backwards starting from yesterday.
    var checkDate = addDays(today, -1);
    while (true) {
      final log = _dailyLogs[dateKey(checkDate)];
      if (log == null || !isDaySuccessful(log)) break;
      streak++;
      checkDate = addDays(checkDate, -1);
    }

    _streakData = StreakData(
      currentStreak: streak,
      longestStreak: max(streak, _streakData.longestStreak),
    );
  }

  Future<void> _persistStreak() async {
    _recalculateStreak();
    await _storage.saveStreakData(_streakData);
  }
}
