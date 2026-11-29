import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EChartValueScale.nice', () {
    test('builds human-round ticks covering the data max', () {
      final scale = EChartValueScale.nice(10845);
      expect(scale.max, 12000);
      expect(scale.ticks, [0, 2000, 4000, 6000, 8000, 10000, 12000]);
    });

    test('uses fallback when data max is non-positive', () {
      final scale = EChartValueScale.nice(0, fallbackMax: 10000);
      expect(scale.max, 10000);
      expect(scale.ticks.first, 0);
      expect(scale.ticks.last, 10000);
    });

    test('extends max above the top tick when the peak is near it', () {
      final scale = EChartValueScale.nice(11900, labelHeadroomInSteps: 0.25);
      expect(scale.ticks.last, 12000);
      expect(scale.max, 12500);
    });
  });
}
