import '../models/weight_log.dart';
import 'days.dart';

/// For each of [logs] (oldest first), the average weight of the 7 calendar
/// days that end on its day. Days without a measurement are left out, so after
/// a long gap the average starts over with the new measurement.
List<double> weightTrend(List<WeightLog> logs) {
  final averages = <double>[];
  var first = 0;
  for (var i = 0; i < logs.length; i++) {
    while (daysBetween(logs[first].date, logs[i].date) >= 7) {
      first++;
    }
    final window = logs.sublist(first, i + 1);
    averages.add(
      window.fold(0.0, (sum, log) => sum + log.weightKg) / window.length,
    );
  }
  return averages;
}
