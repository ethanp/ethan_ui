import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final fullStart = DateTime(2004, 8, 19);
  final fullEnd = DateTime(2026, 12, 9);
  const width = 360.0;

  final windowStart = DateTime(2026, 11, 10);
  final windowEnd = fullEnd;
  final EChartDateFocus aroundWindow = EChartDateFocus(
    date: DateTime(2026, 11, 25),
    nearSpan: const Duration(days: 7),
  );

  EChartScrubberDateAxis magnified() => EChartScrubberDateAxis(
    fullStart: fullStart,
    fullEnd: fullEnd,
    dateFocus: aroundWindow,
  );

  test(
    'both axes put the first day at the left edge and the last at the right',
    () {
      for (final axis in [
        EChartScrubberDateAxis(fullStart: fullStart, fullEnd: fullEnd),
        magnified(),
      ]) {
        expect(axis.xForDate(fullStart, width), closeTo(0, 1e-9));
        expect(axis.xForDate(fullEnd, width), closeTo(width, 1e-9));
        expect(axis.dayOffsetAtX(0, width), 0);
        expect(axis.dateAtX(width, width), fullEnd);
      }
    },
  );

  test('a month in 22 years is almost nothing evenly spaced', () {
    final even = EChartScrubberDateAxis(fullStart: fullStart, fullEnd: fullEnd);
    final double evenWindowWidth =
        even.xForDate(windowEnd, width) - even.xForDate(windowStart, width);
    expect(evenWindowWidth, lessThan(3));
  });

  test('a magnified month keeps a share of the width a thumb can grab', () {
    final axis = magnified();
    final double windowWidth =
        axis.xForDate(windowEnd, width) - axis.xForDate(windowStart, width);
    expect(windowWidth, greaterThan(width * 0.2));
  });

  test('later dates are always to the right, however magnified', () {
    final axis = magnified();
    var previousX = -1.0;
    for (
      var date = fullStart;
      !date.isAfter(fullEnd);
      date = DateTime(date.year, date.month + 1, date.day)
    ) {
      final double x = axis.xForDate(date, width);
      expect(x, greaterThan(previousX));
      previousX = x;
    }
  });

  test('a date near the focus comes back from its own position', () {
    final axis = magnified();
    for (
      var offset = 0;
      offset <= fullEnd.difference(DateTime(2026, 11, 1)).inDays;
      offset++
    ) {
      final date = DateTime(2026, 11, 1 + offset);
      expect(axis.dateAtX(axis.xForDate(date, width), width), date);
    }
  });

  test('a far date comes back within the days one pixel spans there', () {
    final axis = magnified();
    final date = DateTime(2012, 3, 14);
    final double x = axis.xForDate(date, width);
    final DateTime earlier = axis.dateAtX(x - 0.5, width);
    final DateTime later = axis.dateAtX(x + 0.5, width);
    expect(date.isBefore(earlier), isFalse);
    expect(date.isAfter(later), isFalse);
  });

  test('a position off either edge stops at that edge', () {
    final axis = magnified();
    expect(axis.dateAtX(-50, width), fullStart);
    expect(axis.dateAtX(width + 50, width), fullEnd);
  });

  testWidgets('dragging the window moves it without resizing it', (
    tester,
  ) async {
    var visible = EChartVisibleRange(start: windowStart, end: windowEnd);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: StatefulBuilder(
                builder: (context, setState) => EChartAllTimeRangeScrubber(
                  rangeStart: fullStart,
                  rangeEnd: fullEnd,
                  lines: const [],
                  samples: [
                    EChartAllTimeRangeSample(date: fullStart, value: 1),
                    EChartAllTimeRangeSample(date: fullEnd, value: 2),
                  ],
                  dateSpacing:
                      EChartScrubberDateSpacing.magnifiedAroundVisibleRange,
                  visible: visible,
                  onVisibleRangeChanged: (range) =>
                      setState(() => visible = range),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Rect track = tester.getRect(
      find.byKey(const ValueKey('range-scrubber-track')),
    );
    final int daysBefore = visible.inclusiveDayCount;
    await tester.dragFrom(
      Offset(track.right - 60, track.center.dy),
      const Offset(-80, 0),
    );
    await tester.pumpAndSettle();

    expect(visible.start.isBefore(windowStart), isTrue);
    expect(visible.inclusiveDayCount, daysBefore);
  });

  testWidgets('a month can be grabbed and widened from its left handle', (
    tester,
  ) async {
    var visible = EChartVisibleRange(start: windowStart, end: windowEnd);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: StatefulBuilder(
                builder: (context, setState) => EChartAllTimeRangeScrubber(
                  rangeStart: fullStart,
                  rangeEnd: fullEnd,
                  samples: [
                    EChartAllTimeRangeSample(date: fullStart, value: 1),
                    EChartAllTimeRangeSample(date: fullEnd, value: 2),
                  ],
                  dateSpacing:
                      EChartScrubberDateSpacing.magnifiedAroundVisibleRange,
                  visible: visible,
                  onVisibleRangeChanged: (range) =>
                      setState(() => visible = range),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Rect track = tester.getRect(
      find.byKey(const ValueKey('range-scrubber-track')),
    );
    final EChartScrubberDateAxis axis = EChartScrubberDateAxis(
      fullStart: fullStart,
      fullEnd: fullEnd,
      dateFocus: EChartDateFocus(
        date: DateTime(2026, 11, 24),
        nearSpan: const Duration(days: 7),
      ),
    );
    final double leftHandleX =
        track.left + axis.xForDate(windowStart, track.width);
    await tester.dragFrom(
      Offset(leftHandleX + 2, track.center.dy),
      const Offset(-20, 0),
    );
    await tester.pumpAndSettle();

    expect(visible.end, windowEnd);
    expect(visible.inclusiveDayCount, greaterThan(31));
    expect(visible.inclusiveDayCount, lessThan(400));
  });
}
