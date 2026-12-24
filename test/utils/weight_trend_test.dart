import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/models/weight_log.dart';
import 'package:kalori_takip/utils/weight_trend.dart';

void main() {
  List<double> trend(Map<DateTime, double> weights) => weightTrend([
    for (final MapEntry(key: date, value: kg) in weights.entries)
      WeightLog(date: date, weightKg: kg),
  ]);

  test('averages the days so far when there are fewer than 7', () {
    expect(
      trend({
        DateTime(2026, 12, 1): 80,
        DateTime(2026, 12, 2): 82,
        DateTime(2026, 12, 3): 84,
      }),
      [80, 81, 82],
    );
  });

  test('uses the last 7 calendar days, not the last 7 records', () {
    expect(
      trend({
        DateTime(2026, 12, 1): 90,
        DateTime(2026, 12, 7): 80, // the 1st is the 7th day back: still in
        DateTime(2026, 12, 8): 70, // now it is out
        DateTime(2026, 12, 20): 60, // nothing else within 7 days
      }),
      [90, 85, 75, 60],
    );
  });

  test('daily records drop out one by one', () {
    final averages = trend({
      for (var i = 0; i < 10; i++) DateTime(2026, 12, 1 + i): i.toDouble(),
    });
    expect(averages[6], 3); // 0..6
    expect(averages[7], 4); // 1..7
    expect(averages[9], 6); // 3..9
  });

  test('a clock change does not move the window', () {
    // Clocks go forward on 29 March 2026 where daylight saving is used.
    expect(trend({DateTime(2026, 3, 25): 80, DateTime(2026, 3, 31): 90}), [
      80,
      85,
    ]);
    expect(trend({DateTime(2026, 3, 24): 80, DateTime(2026, 3, 31): 90}), [
      80,
      90,
    ]);
  });

  test('nothing in, nothing out', () => expect(trend({}), isEmpty));
}
