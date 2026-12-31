import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_text.dart';
import 'e_calendar_day_presentation.dart';
import 'e_month_stack_day_chrome.dart';
import 'e_month_stack_metrics.dart';

/// A calendar that runs left to right: each Monday-to-Sunday week is a
/// column of seven day cells, with its [weekPresentation] summary underneath.
/// Weekday names stay pinned at the left while the weeks scroll.
///
/// Day cells are square and stay near the month stack's cell size, so a phone
/// fits about eight weeks and a wider window fits more, rather than
/// stretching the columns. The view opens scrolled to the week containing
/// [lastVisibleDate]; earlier weeks back to [firstVisibleDate] are reached by
/// scrolling right to left. Days of the final week after [lastVisibleDate]
/// are drawn as empty cells.
class const EWeekColumnCalendar<TId>({
  required final DateTime firstVisibleDate,
  required final DateTime lastVisibleDate,
  required final ECalendarDayPresentation<TId> Function(DateTime date)
  presentationFor,
  required final void Function(ECalendarDayPresentation<TId> day) onDaySelected,
  final ECalendarPeriodPresentation Function(DateTime weekMonday)?
  weekPresentation,
  final DateTime? today,
}) extends StatefulWidget {
  static const preferredWeekColumnWidth =
      EMonthStackMetrics.preferredCellExtent;
  static const _minimumVisibleWeekCount = 4;
  static const _weekdayGutterWidth = 28.0;
  static const _weekdayLabels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  State<EWeekColumnCalendar<TId>> createState() =>
      _EWeekColumnCalendarState<TId>();
}

class _EWeekColumnCalendarState<TId>() extends State<EWeekColumnCalendar<TId>> {
  static const _captionHeight = 16.0;

  final ScrollController _weekScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_weekScroll.hasClients) return;
      _weekScroll.jumpTo(_weekScroll.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _weekScroll.dispose();
    super.dispose();
  }

  DateTime get _today => (widget.today ?? clock.now()).startOfDay;

  DateTime _mondayOf(DateTime date) =>
      date.startOfDay.shiftedByDays(1 - date.weekday);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double weeksWidth =
            constraints.maxWidth - EWeekColumnCalendar._weekdayGutterWidth;
        final int visibleWeekCount = math.max(
          EWeekColumnCalendar._minimumVisibleWeekCount,
          (weeksWidth / EWeekColumnCalendar.preferredWeekColumnWidth).round(),
        );
        final double weekColumnWidth = weeksWidth / visibleWeekCount;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _weekdayNames(weekColumnWidth),
            Expanded(child: _weekColumns(weekColumnWidth)),
          ],
        );
      },
    );
  }

  Widget _weekdayNames(double dayRowExtent) {
    return SizedBox(
      width: EWeekColumnCalendar._weekdayGutterWidth,
      child: Column(
        children: [
          const SizedBox(height: _captionHeight),
          for (final label in EWeekColumnCalendar._weekdayLabels)
            SizedBox(
              height: dayRowExtent,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  style: EText.caption.inChartFont.copyWith(
                    color: EColors.textMuted,
                    fontSize: 9,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _weekColumns(double weekColumnWidth) {
    final DateTime firstMonday = _mondayOf(widget.firstVisibleDate);
    final DateTime lastMonday = _mondayOf(widget.lastVisibleDate);
    final int weekCount = lastMonday.difference(firstMonday).inDays ~/ 7 + 1;
    return SingleChildScrollView(
      controller: _weekScroll,
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var weekIndex = 0; weekIndex < weekCount; weekIndex++)
            _weekColumn(
              firstMonday.shiftedByDays(weekIndex * 7),
              weekColumnWidth,
              isFirstWeek: weekIndex == 0,
            ),
        ],
      ),
    );
  }

  Widget _weekColumn(
    DateTime weekMonday,
    double weekColumnWidth, {
    required bool isFirstWeek,
  }) {
    final ECalendarPeriodPresentation? summary = widget.weekPresentation?.call(
      weekMonday,
    );
    return SizedBox(
      width: weekColumnWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: _captionHeight,
            child: _monthCaption(weekMonday, isFirstWeek: isFirstWeek),
          ),
          for (var dayOffset = 0; dayOffset < DateTime.daysPerWeek; dayOffset++)
            _dayTile(weekMonday.shiftedByDays(dayOffset), weekColumnWidth),
          if (summary != null && !summary.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: _weekSummary(summary),
            ),
        ],
      ),
    );
  }

  Widget _dayTile(DateTime date, double weekColumnWidth) {
    final ECalendarDayPresentation<TId> presentation = widget.presentationFor(
      date,
    );
    return GestureDetector(
      onTap: () => widget.onDaySelected(presentation),
      child: Semantics(
        button: true,
        label: presentation.semanticsLabel,
        child: EMonthStackDayChrome(
          key: ValueKey('e-cal-day-${date.year}-${date.month}-${date.day}'),
          presentation: presentation,
          cellSize: weekColumnWidth - EMonthStackMetrics.cellMargin * 2,
          isToday: date.sameDayAs(_today),
          isSelected: false,
          showsMultiSelectCheck: false,
        ),
      ),
    );
  }

  /// Stacked, not side by side like the month stack's summary: a column is
  /// only about one cell wide.
  Widget _weekSummary(ECalendarPeriodPresentation summary) {
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${summary.activeDays}d',
            style: EText.body.tiny.inChartFont.copyWith(
              color: EColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (summary.measureCaption != null)
            Text(
              summary.measureCaption!,
              style: EText.caption.inChartFont.copyWith(fontSize: 9),
            ),
        ],
      ),
    );
  }

  /// Names the month above the first week the view opens on and above each
  /// week that contains a 1st; the rest stay blank so the grid reads as one
  /// run of weeks. January also carries its year.
  Widget? _monthCaption(DateTime weekMonday, {required bool isFirstWeek}) {
    DateTime? monthStart = isFirstWeek
        ? DateTime(weekMonday.year, weekMonday.month, 1)
        : null;
    for (var dayOffset = 0; dayOffset < DateTime.daysPerWeek; dayOffset++) {
      final DateTime date = weekMonday.shiftedByDays(dayOffset);
      if (date.day == 1) monthStart = DateTime(date.year, date.month, 1);
    }
    if (monthStart == null) return null;
    final String caption = monthStart.month == DateTime.january
        ? DateFormat("MMM ''yy").format(monthStart)
        : DateFormat.MMM().format(monthStart);
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Text(
        caption,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.visible,
        style: EText.caption.inChartFont.copyWith(
          color: EColors.textMuted,
          fontSize: 9,
        ),
      ),
    );
  }
}
