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

  group('EChartValueScale.caption', () {
    List<String> captionsUpTo(double dataMax, {String tickSuffix = ''}) {
      final scale = EChartValueScale.nice(dataMax, tickSuffix: tickSuffix);
      return [for (final tick in scale.ticks) scale.caption(tick)];
    }

    test('writes ticks 0.05 apart with two decimals', () {
      expect(captionsUpTo(0.2, tickSuffix: 'M'), [
        '0M',
        '0.05M',
        '0.10M',
        '0.15M',
        '0.20M',
      ]);
    });

    test('never repeats a label, however small the values', () {
      for (var dataMax = 0.0001; dataMax < 1000; dataMax *= 1.3) {
        final captions = captionsUpTo(dataMax);
        expect(
          captions.toSet(),
          hasLength(captions.length),
          reason: '$dataMax',
        );
      }
    });

    test('keeps one decimal on steps of a tenth or a half', () {
      expect(captionsUpTo(0.4), ['0', '0.1', '0.2', '0.3', '0.4']);
      expect(captionsUpTo(2), ['0', '0.5', '1', '1.5', '2']);
    });

    test('keeps whole steps free of decimals', () {
      expect(captionsUpTo(80), ['0', '20', '40', '60', '80']);
    });

    test('writes quarter steps exactly and thirds in two digits', () {
      const quarters = EChartValueScale(
        min: 0,
        max: 0.5,
        ticks: [0, 0.25, 0.5],
      );
      expect(quarters.ticks.map(quarters.caption), ['0', '0.25', '0.50']);
      const thirds = EChartValueScale(
        min: 0,
        max: 1,
        ticks: [0, 1 / 3, 2 / 3, 1],
      );
      expect(thirds.ticks.map(thirds.caption), ['0', '0.33', '0.67', '1']);
    });
  });
}
