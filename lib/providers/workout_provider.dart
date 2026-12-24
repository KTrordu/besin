import 'package:flutter/foundation.dart';
import '../models/exercise_log.dart';
import '../services/storage_service.dart';
import '../utils/days.dart';

/// Owns per-day exercise logs (sets/reps/weights) — orthogonal to the
/// nutrition state, persisted under its own key.
class WorkoutProvider extends ChangeNotifier {
  final StorageService _storage;
  final DateTime Function() _clock;

  WorkoutProvider({
    StorageService? storage,
    DateTime Function() clock = DateTime.now,
  })  : _storage = storage ?? StorageService(),
        _clock = clock {
    _currentDay = _today();
    _selectedDate = _currentDay;
  }

  Map<String, List<ExerciseEntry>> _logs = {};
  List<SavedExercise> _savedExercises = [];
  late DateTime _selectedDate;

  /// The day that counted as "today" at the last [refreshToday].
  late DateTime _currentDay;
  bool _isLoading = true;

  bool get isLoading => _isLoading;
  DateTime get selectedDate => _selectedDate;

  DateTime _today() {
    final now = _clock();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> init() async {
    await _storage.ensureInitialized();
    // Own growable copies — never mutate collections handed out by storage.
    final loaded = await _storage.loadExerciseLogs();
    _logs = {for (final e in loaded.entries) e.key: List.of(e.value)};
    _savedExercises = List.of(await _storage.loadSavedExercises());
    _isLoading = false;
    notifyListeners();
  }

  void selectDate(DateTime date) {
    _selectedDate = DateTime(date.year, date.month, date.day);
    notifyListeners();
  }

  /// Moves on to the new day if the date has changed since the last check. The
  /// selection follows only when it was on the old "today"; a day the user
  /// picked on purpose stays selected.
  void refreshToday() {
    final today = _today();
    if (today == _currentDay) return;
    if (_selectedDate == _currentDay) _selectedDate = today;
    _currentDay = today;
    notifyListeners();
  }

  List<ExerciseEntry> get currentEntries =>
      List.unmodifiable(_logs[dateKey(_selectedDate)] ?? const []);

  /// The first day with an exercise, or null without any.
  DateTime? get firstDay {
    final days = [
      for (final e in _logs.entries)
        if (e.value.isNotEmpty) e.key,
    ]..sort();
    return days.isEmpty ? null : DateTime.parse(days.first);
  }

  List<ExerciseEntry> entriesFor(DateTime date) =>
      List.unmodifiable(_logs[dateKey(date)] ?? const []);

  /// Distinct exercise names across all days, case-insensitively deduped,
  /// most recently used first. Feeds the add-exercise autocomplete.
  List<String> get knownExerciseNames {
    final byLower = <String, (DateTime, String)>{};
    for (final list in _logs.values) {
      for (final e in list) {
        final key = e.name.toLowerCase();
        final prev = byLower[key];
        if (prev == null || e.timestamp.isAfter(prev.$1)) {
          byLower[key] = (e.timestamp, e.name);
        }
      }
    }
    final entries = byLower.values.toList()
      ..sort((a, b) => b.$1.compareTo(a.$1));
    return entries.map((e) => e.$2).toList();
  }

  /// Chronological (date, entry) series for one exercise name — feeds the
  /// per-exercise progression charts.
  List<(DateTime, ExerciseEntry)> historyFor(String name) {
    final lower = name.toLowerCase();
    final result = <(DateTime, ExerciseEntry)>[];
    _logs.forEach((key, entries) {
      final date = DateTime.parse(key);
      for (final e in entries) {
        if (e.name.toLowerCase() == lower) result.add((date, e));
      }
    });
    result.sort((a, b) => a.$1.compareTo(b.$1));
    return result;
  }

  // ── Saved exercises (templates) ───────────────

  List<SavedExercise> get savedExercises =>
      List.unmodifiable(_savedExercises);

  bool isExerciseSaved(String name) {
    final lower = name.toLowerCase();
    return _savedExercises.any((e) => e.name.toLowerCase() == lower);
  }

  /// Saves (or, when a template with the same name already exists,
  /// overwrites) an exercise template.
  Future<void> addSavedExercise(SavedExercise exercise) async {
    final lower = exercise.name.toLowerCase();
    _savedExercises.removeWhere((e) => e.name.toLowerCase() == lower);
    _savedExercises.add(exercise);
    await _storage.saveSavedExercises(_savedExercises);
    notifyListeners();
  }

  Future<void> deleteSavedExercise(String id) async {
    _savedExercises.removeWhere((e) => e.id == id);
    await _storage.saveSavedExercises(_savedExercises);
    notifyListeners();
  }

  /// Removes the template whose name matches [name] (case-insensitive).
  Future<void> deleteSavedExerciseByName(String name) async {
    final lower = name.toLowerCase();
    _savedExercises.removeWhere((e) => e.name.toLowerCase() == lower);
    await _storage.saveSavedExercises(_savedExercises);
    notifyListeners();
  }

  /// Logs a fresh entry for the selected day from a saved template.
  Future<void> addEntryFromSaved(SavedExercise exercise) async {
    await addEntry(ExerciseEntry(
      id: 'ex_${DateTime.now().millisecondsSinceEpoch}',
      name: exercise.name,
      sets: List.of(exercise.sets),
      timestamp: DateTime.now(),
    ));
  }

  // Dialogs and sheets pass the [day] they were opened on: the selected date
  // can move on at midnight while they are still open.

  Future<void> addEntry(ExerciseEntry entry, {DateTime? day}) async {
    final key = dateKey(day ?? _selectedDate);
    _logs.putIfAbsent(key, () => []).add(entry);
    await _storage.saveExerciseLogs(_logs);
    notifyListeners();
  }

  Future<void> updateEntry(ExerciseEntry entry, {DateTime? day}) async {
    final key = dateKey(day ?? _selectedDate);
    final list = _logs[key];
    if (list == null) return;
    final idx = list.indexWhere((e) => e.id == entry.id);
    if (idx < 0) return;
    list[idx] = entry;
    await _storage.saveExerciseLogs(_logs);
    notifyListeners();
  }

  Future<void> deleteEntry(String entryId, {DateTime? day}) async {
    final key = dateKey(day ?? _selectedDate);
    final list = _logs[key];
    if (list == null) return;
    list.removeWhere((e) => e.id == entryId);
    if (list.isEmpty) _logs.remove(key);
    await _storage.saveExerciseLogs(_logs);
    notifyListeners();
  }

  Future<void> addSet(String entryId, ExerciseSet set, {DateTime? day}) async {
    final key = dateKey(day ?? _selectedDate);
    final list = _logs[key];
    if (list == null) return;
    final idx = list.indexWhere((e) => e.id == entryId);
    if (idx < 0) return;
    list[idx] = list[idx].copyWith(sets: [...list[idx].sets, set]);
    await _storage.saveExerciseLogs(_logs);
    notifyListeners();
  }

  Future<void> removeSet(String entryId, int setIndex, {DateTime? day}) async {
    final key = dateKey(day ?? _selectedDate);
    final list = _logs[key];
    if (list == null) return;
    final idx = list.indexWhere((e) => e.id == entryId);
    if (idx < 0) return;
    final sets = [...list[idx].sets];
    if (setIndex < 0 || setIndex >= sets.length) return;
    sets.removeAt(setIndex);
    list[idx] = list[idx].copyWith(sets: sets);
    await _storage.saveExerciseLogs(_logs);
    notifyListeners();
  }
}
