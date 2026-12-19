import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final today = DateTime(2026, 9, 12);

  ECalendarDayPresentation<DateTime> emptyDay(DateTime date) {
    final day = date.startOfDay;
    return ECalendarDayPresentation(
      date: day,
      id: day,
      semanticsLabel: 'empty ${day.day}',
      visual: const ECalendarDayEmpty(),
    );
  }

  Future<void> pumpCalendar(
    WidgetTester tester, {
    void Function(ECalendarDayPresentation<DateTime> day)? onDaySelected,
    bool withWeekSummaries = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: ETheme.material3Dark,
        home: Scaffold(
          body: EWeekColumnCalendar<DateTime>(
            firstVisibleDate: DateTime(2026, 6, 1),
            lastVisibleDate: today,
            today: today,
            presentationFor: emptyDay,
            weekPresentation: withWeekSummaries
                ? (weekMonday) => const ECalendarPeriodPresentation(
                    activeDays: 3,
                    measureCaption: '120m',
                  )
                : null,
            onDaySelected: onDaySelected ?? (_) {},
          ),
        ),
      ),
    );
  }

  testWidgets('opens on the latest weeks, about eight across', (tester) async {
    tester.view.physicalSize = const Size(360, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpCalendar(tester);
    await tester.pumpAndSettle();

    final Finder latestMonday = find.byKey(
      const ValueKey('e-cal-day-2026-9-7'),
    );
    final Finder seventhMondayBack = find.byKey(
      const ValueKey('e-cal-day-2026-7-20'),
    );
    final Finder eighthMondayBack = find.byKey(
      const ValueKey('e-cal-day-2026-7-13'),
    );
    expect(tester.getTopLeft(latestMonday).dx, lessThan(360));
    expect(tester.getTopLeft(seventhMondayBack).dx, greaterThan(0));
    expect(tester.getTopLeft(eighthMondayBack).dx, lessThan(0));
  });

  testWidgets('day cells are square', (tester) async {
    tester.view.physicalSize = const Size(360, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpCalendar(tester);
    await tester.pumpAndSettle();

    final Size cellSize = tester.getSize(
      find.byKey(const ValueKey('e-cal-day-2026-9-7')),
    );
    expect(cellSize.width, cellSize.height);
  });

  testWidgets('earlier weeks scroll in from the left', (tester) async {
    tester.view.physicalSize = const Size(360, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpCalendar(tester);
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('e-cal-day-2026-9-7')),
      const Offset(3000, 0),
    );
    await tester.pumpAndSettle();

    final Finder firstMonday = find.byKey(const ValueKey('e-cal-day-2026-6-1'));
    expect(tester.getTopLeft(firstMonday).dx, greaterThanOrEqualTo(0));
  });

  testWidgets('tapping a day reports it', (tester) async {
    tester.view.physicalSize = const Size(360, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final List<DateTime> tappedDates = [];

    await pumpCalendar(
      tester,
      onDaySelected: (day) => tappedDates.add(day.date),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('e-cal-day-2026-9-9')));

    expect(tappedDates, [DateTime(2026, 9, 9)]);
  });

  testWidgets('week summaries fit under their columns on a phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpCalendar(tester, withWeekSummaries: true);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('120m'), findsWidgets);
  });

  testWidgets('a wide window fits more weeks instead of wider cells', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpCalendar(tester);
    await tester.pumpAndSettle();

    final Finder firstMonday = find.byKey(const ValueKey('e-cal-day-2026-6-1'));
    final Finder latestMonday = find.byKey(
      const ValueKey('e-cal-day-2026-9-7'),
    );
    final double columnWidth =
        tester.getSize(latestMonday).width + EMonthStackMetrics.cellMargin * 2;
    expect(tester.getTopLeft(firstMonday).dx, greaterThan(0));
    expect(
      columnWidth,
      lessThan(EWeekColumnCalendar.preferredWeekColumnWidth * 1.5),
    );
  });
}
