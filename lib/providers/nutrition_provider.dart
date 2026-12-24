import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/daily_log.dart';
import '../models/meal.dart';
import '../models/streak.dart';
import '../models/weight_log.dart';
import '../services/storage_service.dart';
import '../utils/change_queue.dart';
import '../utils/days.dart';

/// A meal after [NutritionProvider.moveMeal], and what is needed to undo it.
typedef MovedMeal = ({String oldId, int oldIndex, Meal meal});

class NutritionProvider extends ChangeNotifier {
  final StorageService _storage;
  final DateTime Function() _clock;

  /// Every change runs in here and follows the same rule: write the new value
  /// first, then show it. One that cannot be written throws and leaves nothing
  /// behind, neither here nor for the changes after it.
  final _changes = ChangeQueue();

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
    await _changes.run(_persistStreak);
  }

  // ── Meal CRUD ─────────────────────────────────
  //
  // Forms pass the [day] they were opened on: the selected date can move on at
  // midnight while a form is still open. Without it the selected date is used.

  bool hasMeal(String mealId, {required DateTime day}) =>
      dailyLogOf(day).meals.any((m) => m.id == mealId);

  /// A meal with the same id is replaced: saving a form twice adds one meal.
  Future<void> addMeal(Meal meal, {DateTime? day}) {
    final date = day ?? _selectedDate;
    return _changes.run(() => _addMeal(meal, date));
  }

  Future<void> _addMeal(Meal meal, DateTime day) {
    final log = dailyLogOf(day);
    return _saveMeals(
      dateKey(day),
      log,
      hasMeal(meal.id, day: day)
          ? _replaced(log.meals, meal)
          : [...log.meals, meal],
    );
  }

  static List<Meal> _replaced(List<Meal> meals, Meal updated) => [
    for (final m in meals) m.id == updated.id ? updated : m,
  ];

  /// Adds a copy of [meal] to [day] and returns it. A copy of a meal from a
  /// cooked dish is taken from the dish as well, if enough is left. Otherwise,
  /// or without [keepsCooked], it has no [Meal.cooked].
  Future<Meal> copyMeal(
    Meal meal, {
    required DateTime day,
    bool keepsCooked = true,
  }) =>
      _changes.run(() async {
        final share = meal.cooked;
        final copy = meal.duplicate(
          // Two copies made at the same moment must not replace each other.
          id: _newMealId((id) => hasMeal(id, day: day)),
          timestamp: DateTime.now(),
          keepsCooked:
              keepsCooked &&
              share != null &&
              // Sums of parts are not exact.
              share.part <= partLeftOf(share.dishId) + 1e-9,
        );
        await _addMeal(copy, day);
        return copy;
      });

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
  }) => _changes.run(() async {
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
  });

  Future<void> _saveMeals(String key, DailyLog log, List<Meal> meals) =>
      _saveDays({key: log.copyWith(meals: meals)});

  /// Stores [days] in one write, or changes nothing and throws.
  Future<void> _saveDays(Map<String, DailyLog> days) async {
    final logs = {..._dailyLogs, ...days};
    await _storage.saveDailyLogs(logs);
    _dailyLogs = logs;
    await _persistStreak();
    notifyListeners();
  }

  Future<void> updateMeal(Meal updated, {DateTime? day}) =>
      _changeMeals(day, (meals) => _replaced(meals, updated));

  Future<void> deleteMeal(String mealId, {DateTime? day}) => _changeMeals(
    day,
    (meals) => [
      for (final m in meals)
        if (m.id != mealId) m,
    ],
  );

  Future<void> _changeMeals(
    DateTime? day,
    List<Meal> Function(List<Meal> meals) change,
  ) {
    final key = dateKey(day ?? _selectedDate);
    return _changes.run(() async {
      final log = _dailyLogs[key];
      if (log != null) await _saveMeals(key, log, change(log.meals));
    });
  }

  // ── Cooked dishes ─────────────────────────────

  Map<String, DailyLog>? _eatenFrom;
  Map<String, double> _eaten = {};

  /// How much of the cooked dish [dishId] no meal has taken yet, as a part of
  /// the whole dish. Always worked out from the meals of all days, so deleting,
  /// moving or undoing one never leaves a wrong amount behind.
  double partLeftOf(String dishId) {
    // Every change replaces the whole map.
    if (!identical(_eatenFrom, _dailyLogs)) {
      _eatenFrom = _dailyLogs;
      _eaten = {};
      for (final log in _dailyLogs.values) {
        for (final meal in log.meals) {
          final share = meal.cooked;
          if (share == null) continue;
          _eaten[share.dishId] = (_eaten[share.dishId] ?? 0) + share.part;
        }
      }
    }
    final left = 1 - (_eaten[dishId] ?? 0.0);
    // What is left over from adding up the parts is nothing.
    return left < 1e-9 ? 0 : left;
  }

  // ── Goals ─────────────────────────────────────

  /// Changes the goals from today on, and the water settings if given. Every
  /// logged day carries its own copy of the goals; past days keep theirs.
  /// Everything is stored together: the days never differ from the default.
  Future<void> updateDefaultGoals(
    DailyGoals goals, {
    int? waterGoalMl,
    int? waterGlassMl,
  }) => _changes.run(() async {
    final todayKey = dateKey(_today());
    final logs = {
      for (final MapEntry(:key, value: log) in _dailyLogs.entries)
        key: key.compareTo(todayKey) >= 0 ? log.copyWith(goals: goals) : log,
    };
    final goalMl = waterGoalMl ?? _waterGoalMl;
    final glassMl = waterGlassMl ?? _waterGlassMl;
    await _storage.saveGoals(
      goals: goals,
      days: logs,
      waterGoalMl: goalMl,
      waterGlassMl: glassMl,
    );
    _defaultGoals = goals;
    _dailyLogs = logs;
    _waterGoalMl = goalMl;
    _waterGlassMl = glassMl;
    await _persistStreak();
    notifyListeners();
  });

  // ── Settings ──────────────────────────────────

  Future<void> _set(
    Future<void> Function() write,
    void Function() apply, {
    bool affectsStreak = false,
  }) => _changes.run(() async {
    await write();
    apply();
    if (affectsStreak) await _persistStreak();
    notifyListeners();
  });

  Future<void> setEnableWorkoutTracking(bool v) => _set(
    () => _storage.saveEnableWorkoutTracking(v),
    () => _enableWorkoutTracking = v,
  );

  Future<void> setTrackProtein(bool v) => _set(
    () => _storage.saveTrackProtein(v),
    () => _trackProtein = v,
  );

  Future<void> setTrackCarbs(bool v) => _set(
    () => _storage.saveTrackCarbs(v),
    () => _trackCarbs = v,
  );

  Future<void> setTrackFat(bool v) => _set(
    () => _storage.saveTrackFat(v),
    () => _trackFat = v,
  );

  Future<void> addCustomNutrient(String name) => _changes.run(() async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || _customNutrients.contains(trimmed)) return;
    await _saveCustomNutrients([..._customNutrients, trimmed]);
  });

  Future<void> removeCustomNutrient(String name) => _changes.run(
    () => _saveCustomNutrients([
      for (final n in _customNutrients)
        if (n != name) n,
    ]),
  );

  Future<void> _saveCustomNutrients(List<String> nutrients) async {
    await _storage.saveCustomNutrients(nutrients);
    _customNutrients = nutrients;
    notifyListeners();
  }

  // ── Streak rules ──────────────────────────────

  Future<void> setStreakRequireCalories(bool v) => _set(
    () => _storage.saveStreakRequireCalories(v),
    () => _streakRequireCalories = v,
    affectsStreak: true,
  );

  Future<void> setStreakRequireProtein(bool v) => _set(
    () => _storage.saveStreakRequireProtein(v),
    () => _streakRequireProtein = v,
    affectsStreak: true,
  );

  Future<void> setStreakRequireCarbs(bool v) => _set(
    () => _storage.saveStreakRequireCarbs(v),
    () => _streakRequireCarbs = v,
    affectsStreak: true,
  );

  Future<void> setStreakRequireFat(bool v) => _set(
    () => _storage.saveStreakRequireFat(v),
    () => _streakRequireFat = v,
    affectsStreak: true,
  );

  Future<void> updateStreakThreshold(double value) {
    final threshold = value.clamp(0.50, 1.00);
    return _set(
      () => _storage.saveStreakThreshold(threshold),
      () => _streakThreshold = threshold,
      affectsStreak: true,
    );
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
  }) {
    final date = DateTime(day.year, day.month, day.day);
    final replaced = {dateKey(date), if (replacing != null) dateKey(replacing)};
    return _changeWeights(
      (logs) => [
        for (final w in logs)
          if (!replaced.contains(dateKey(w.date))) w,
        WeightLog(date: date, weightKg: weightKg),
      ]..sort((a, b) => a.date.compareTo(b.date)),
    );
  }

  Future<void> deleteWeight(DateTime day) {
    final key = dateKey(day);
    return _changeWeights(
      (logs) => [
        for (final w in logs)
          if (dateKey(w.date) != key) w,
      ],
    );
  }

  Future<void> _changeWeights(
    List<WeightLog> Function(List<WeightLog> logs) change,
  ) => _changes.run(() async {
    final logs = change(_weightLogs);
    await _storage.saveWeightLogs(logs);
    _weightLogs = logs;
    notifyListeners();
  });

  // ── Selected day ──────────────────────────────

  Future<void> updateWorkoutType(WorkoutType type) =>
      _changeSelectedDay((log) => log.copyWith(workoutType: type));

  Future<void> addWater(int ml) => _changeSelectedDay(
    (log) =>
        log.copyWith(waterIntake: (log.waterIntake + ml).clamp(0, 10000)),
  );

  Future<void> updateCheatDay(bool isCheat) =>
      _changeSelectedDay((log) => log.copyWith(isCheatDay: isCheat));

  /// The day that is selected now, even if the change has to wait.
  Future<void> _changeSelectedDay(DailyLog Function(DailyLog log) change) {
    final day = _selectedDate;
    return _changes.run(
      () => _saveDays({dateKey(day): change(dailyLogOf(day))}),
    );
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

  /// Never fails: the streak follows from the days, which are stored already.
  Future<void> _persistStreak() async {
    _recalculateStreak();
    try {
      await _storage.saveStreakData(_streakData);
    } catch (_) {
      // Stored with the next change.
    }
  }
}
