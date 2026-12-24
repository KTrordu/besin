import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/screens/stats_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('the chart shows every measurement and the 7-day average', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final app = await TestApp.create();
    await app.nutrition.saveWeight(80, day: DateTime(2026, 12, 1));
    await app.nutrition.saveWeight(82, day: DateTime(2026, 12, 3));
    await app.nutrition.saveWeight(90, day: DateTime(2026, 12, 20));
    await app.pump(t, const StatsScreen());

    final data = t.widget<LineChart>(find.byType(LineChart)).data;
    final [measured, average] = data.lineBarsData;
    expect(measured.spots, const [
      FlSpot(0, 80),
      FlSpot(2, 82),
      FlSpot(19, 90),
    ]);
    expect(measured.dotData.show, isTrue);
    expect(average.spots, const [FlSpot(0, 80), FlSpot(2, 81), FlSpot(19, 90)]);
    expect(find.text(en.weightMeasurement), findsOneWidget);
    expect(find.text(en.weightAverage7), findsOneWidget);

    final tooltip = data.lineTouchData.touchTooltipData.getTooltipItems([
      LineBarSpot(measured, 0, measured.spots[1]),
      LineBarSpot(average, 1, average.spots[1]),
    ]);
    expect(tooltip.first!.text, '03/12/26\n82 kg');
    expect(tooltip.last!.text, '${en.weightAverage7}\n81 kg');
  });
}
