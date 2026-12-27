import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EChartDateScale', () {
    test('multi-year charts tick each January and skip mid-year months', () {
      final scale = EChartDateScale(
        start: DateTime(2021, 3, 1),
        end: DateTime(2026, 9, 1),
        plotWidth: 660,
      );

      expect(scale.tickDays, [
        DateTime(2022),
        DateTime(2023),
        DateTime(2024),
        DateTime(2025),
        DateTime(2026),
      ]);
      expect(scale.caption(DateTime(2025)), '2025');
    });

    test('years too many to label are skipped at one steady step', () {
      final scale = EChartDateScale(
        start: DateTime(2006, 12, 28),
        end: DateTime(2026, 12, 23),
        plotWidth: 350,
      );

      expect(scale.tickDays, [
        DateTime(2010),
        DateTime(2014),
        DateTime(2018),
        DateTime(2022),
        DateTime(2026),
      ]);
    });

    test('a wide 12-month plot ticks each month, including across years', () {
      final scale = EChartDateScale(
        start: DateTime(2025, 10, 1),
        end: DateTime(2026, 9, 12),
        plotWidth: 2200,
      );

      expect(scale.tickDays, [
        DateTime(2025, 10, 1),
        DateTime(2025, 11, 1),
        DateTime(2025, 12, 1),
        DateTime(2026, 1, 1),
        DateTime(2026, 2, 1),
        DateTime(2026, 3, 1),
        DateTime(2026, 4, 1),
        DateTime(2026, 5, 1),
        DateTime(2026, 6, 1),
        DateTime(2026, 7, 1),
        DateTime(2026, 8, 1),
        DateTime(2026, 9, 1),
      ]);
      expect(scale.caption(DateTime(2025, 10, 1)), 'Oct 25');
      expect(scale.caption(DateTime(2026, 9, 1)), 'Sep 26');
    });

    test('same-year multi-month charts keep quarter-month ticks', () {
      final scale = EChartDateScale(
        start: DateTime(2026, 2, 1),
        end: DateTime(2026, 11, 1),
        plotWidth: 660,
      );

      expect(scale.tickDays, [
        DateTime(2026, 4, 1),
        DateTime(2026, 7, 1),
        DateTime(2026, 10, 1),
      ]);
      expect(scale.caption(DateTime(2026, 7, 1)), 'Jul');
    });
  });
}
