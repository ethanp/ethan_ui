import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('taps and sideways drags scrub the plot, a scroll does not', (
    tester,
  ) async {
    final scrubbedDates = <DateTime>[];
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SingleChildScrollView(
          child: SizedBox(
            height: 1200,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 472,
                height: 200,
                child: EChart<int>(
                  start: DateTime(2000),
                  end: DateTime(2040),
                  valueScale: EChartValueScale.nice(1),
                  series: const [],
                  onPlotScrubbed: (local, plot) =>
                      scrubbedDates.add(plot.dateForX(local.dx)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // 36 of padding on each side leaves 400 for 40 years.
    final Offset plotStart =
        tester.getTopLeft(find.byType(EChart<int>)) + const Offset(36, 100);

    await tester.tapAt(plotStart + const Offset(100, 0));
    expect(scrubbedDates.single.year, closeTo(2010, 1));

    scrubbedDates.clear();
    final finger = await tester.startGesture(plotStart + const Offset(100, 0));
    await finger.moveBy(const Offset(100, 0));
    await finger.moveBy(const Offset(100, 0));
    await finger.up();
    expect(scrubbedDates.last.year, closeTo(2030, 1));

    scrubbedDates.clear();
    await tester.dragFrom(
      plotStart + const Offset(100, 0),
      const Offset(0, 60),
    );
    expect(scrubbedDates, isEmpty);
  });
}
