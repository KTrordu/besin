import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../providers/nutrition_provider.dart';
import '../providers/workout_provider.dart';

/// Tells the providers when a new day may have started: at midnight while the
/// app is open, and whenever it returns to the foreground.
class DayChangeWatcher extends StatefulWidget {
  const DayChangeWatcher({
    super.key,
    required this.child,
    this.clock = DateTime.now,
  });

  final Widget child;
  final DateTime Function() clock;

  @override
  State<DayChangeWatcher> createState() => _DayChangeWatcherState();
}

class _DayChangeWatcherState extends State<DayChangeWatcher>
    with WidgetsBindingObserver {
  Timer? _midnightTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnight();
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Timers stand still while the device sleeps, so check again on return.
    if (state == AppLifecycleState.resumed) _check();
  }

  void _scheduleMidnight() {
    _midnightTimer?.cancel();
    final now = widget.clock();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _midnightTimer = Timer(
      midnight.difference(now) + const Duration(seconds: 1),
      _check,
    );
  }

  void _check() {
    context.read<NutritionProvider>().refreshToday();
    context.read<WorkoutProvider>().refreshToday();
    _scheduleMidnight();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
