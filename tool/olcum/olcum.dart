// Büyük veriyle süre ölçümü. Uygulamanın gerçek provider ve depolama kodunu
// sahte kayıtlarla çalıştırır; uygulamaya eklenmez. Çalıştıran: olcum.py
//
//   flutter build apk --profile --target-platform android-x64 -t tool/olcum/olcum.dart
//
// Sonuç logcat'e "OLCUM {json}" satırı olarak yazılır. Süreler milisaniye.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/providers/food_library_provider.dart';
import 'package:kalori_takip/providers/nutrition_provider.dart';
import 'package:kalori_takip/providers/workout_provider.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _repeats = 15;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final results = <String, Object>{};

  // Soğuk açılış: diskten okuma, çözümleme ve seri hesabı. Süreç başlarken
  // telefonun o anki yükünden çok etkilenir; veri boyutunun payı için aşağıdaki
  // "load" ölçümüne bakılır.
  final watch = Stopwatch()..start();
  final storage = StorageService();
  final nutrition = NutritionProvider(storage: storage);
  await Future.wait([
    nutrition.init(),
    FoodLibraryProvider(storage: storage).init(),
    WorkoutProvider(storage: storage).init(),
  ]);
  results['init'] = watch.elapsedMicroseconds / 1000;
  results['days'] = nutrition.allDailyLogs.length;

  runApp(const ColoredBox(color: Colors.green));
  await Future<void>.delayed(const Duration(seconds: 1));

  // [total]: kayıt diske yazılana kadar. [blocked]: arayüzün donduğu en uzun
  // süre (2 ms'de bir çalışan zamanlayıcının en büyük gecikmesi).
  Future<void> measure(String name, Future<void> Function(int i) action) async {
    final total = <double>[];
    final blocked = <double>[];
    for (var i = 0; i < _repeats; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      var longest = 0;
      var running = true;
      final gap = Stopwatch()..start();
      Future<void> tick() async {
        while (running) {
          await Future<void>.delayed(const Duration(milliseconds: 2));
          if (gap.elapsedMicroseconds > longest) {
            longest = gap.elapsedMicroseconds;
          }
          gap.reset();
        }
      }

      final ticking = tick();
      final watch = Stopwatch()..start();
      await action(i);
      total.add(watch.elapsedMicroseconds / 1000);
      running = false;
      await ticking;
      blocked.add(longest / 1000);
    }
    results[name] = total;
    results['${name}Blocked'] = blocked;
  }

  // Aynı iş, ısınmış uygulamada: dosya yeniden okunur ve çözümlenir.
  final prefs = await SharedPreferences.getInstance();
  await measure('load', (_) async {
    await prefs.reload();
    final again = StorageService();
    await Future.wait([
      NutritionProvider(storage: again).init(),
      FoodLibraryProvider(storage: again).init(),
      WorkoutProvider(storage: again).init(),
    ]);
  });
  await measure(
    'addMeal',
    (i) => nutrition.addMeal(
      Meal(
        id: 'olcum_$i',
        name: 'Yulaf ezmesi',
        calories: 150,
        protein: 5,
        carbs: 27,
        fat: 3,
        timestamp: DateTime.now(),
        mealTime: TimeOfDay.now(),
        mealType: MealType.breakfast,
      ),
    ),
  );
  await measure('addWater', (_) => nutrition.addWater(250));
  var bytes = 0;
  await measure('backup', (_) async {
    bytes = (await storage.encodeBackup()).bytes.length;
  });
  results['backupBytes'] = bytes;

  final text = jsonEncode(results);
  // Uzun logcat satırları kesilir.
  for (var i = 0; i < text.length; i += 800) {
    // ignore: avoid_print
    print('OLCUM ${text.substring(i, (i + 800).clamp(0, text.length))}');
  }
  // ignore: avoid_print
  print('OLCUM_BITTI');
}
