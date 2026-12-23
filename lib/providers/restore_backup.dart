import 'dart:io';
import 'food_library_provider.dart';
import 'nutrition_provider.dart';
import 'workout_provider.dart';

/// Restores a JSON backup and reloads every provider from disk. A provider
/// left with its old data would write it over the restored data on its next
/// save. Throws without changing anything when the backup cannot be applied.
/// Old safety copies are deleted only once everything has succeeded.
Future<void> restoreBackup(
  String jsonString, {
  required NutritionProvider nutrition,
  required FoodLibraryProvider library,
  required WorkoutProvider workout,
}) async {
  final safetyCopy = await nutrition.importBackup(jsonString);
  await Future.wait([nutrition.init(), library.init(), workout.init()]);
  try {
    await nutrition.deleteOldSafetyCopies(safetyCopy);
  } on FileSystemException {
    // The data is restored; the leftovers go after the next restore.
  }
}
