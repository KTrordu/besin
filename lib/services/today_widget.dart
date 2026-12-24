import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../providers/nutrition_provider.dart';
import '../utils/days.dart';

/// Keeps the Android home screen widget (`TodayWidget.kt`) up to date. After
/// every change it hands over a small summary of today, which Android stores
/// apart from the records: it is in no backup, and a failure here never
/// touches them.
class TodayWidgetUpdater {
  TodayWidgetUpdater(this._nutrition);

  static const channel = MethodChannel('com.voxellence.besin/today_widget');

  final NutritionProvider _nutrition;
  Map<String, Object>? _last;

  void start() {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    _nutrition.addListener(_update);
    _update();
  }

  void stop() => _nutrition.removeListener(_update);

  /// The default goals are for the days after [day], until the app is opened
  /// again.
  static Map<String, Object> summaryOf(NutritionProvider nutrition) {
    final log = nutrition.dailyLogOf(nutrition.today);
    final defaults = nutrition.defaultGoals;
    return {
      'day': dateKey(nutrition.today),
      'caloriesLeft': (log.goals.calories - log.totalCalories).round(),
      'calorieGoal': log.goals.calories.round(),
      'proteinLeft': (log.goals.protein - log.totalProtein).round(),
      'proteinGoal': log.goals.protein.round(),
      'showsProtein': nutrition.trackProtein,
      'water': log.waterIntake,
      'waterGoal': nutrition.waterGoalMl,
      'defaultCalories': defaults.calories.round(),
      'defaultProtein': defaults.protein.round(),
    };
  }

  Future<void> _update() async {
    try {
      final summary = summaryOf(_nutrition);
      if (mapEquals(summary, _last)) return;
      _last = summary;
      await channel.invokeMethod<void>('update', summary);
    } catch (e) {
      _last = null; // try again after the next change
      debugPrint('The home screen widget could not be updated: $e');
    }
  }
}
