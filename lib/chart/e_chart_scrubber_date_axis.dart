import 'dart:math' as math;

import 'package:ethan_utils/ethan_utils.dart';

import 'e_chart_date_focus.dart';

/// Where each date sits across a range scrubber's width. The minimap, the
/// visible-range window and the drag handling all read it, so they cannot
/// disagree about where a date is.
///
/// Every calendar day gets the same width unless a [dateFocus] is given, which
/// widens the days around its own date and squeezes the far ones together.
/// Dates are whole days; [fullStart] and [fullEnd] are the two ends.
class EChartScrubberDateAxis({
  required final DateTime fullStart,
  required final DateTime fullEnd,
  final EChartDateFocus? dateFocus,
}) {
  final int _startDayNumber = _calendarDayNumber(fullStart);
  final int _spanDays =
      _calendarDayNumber(fullEnd) - _calendarDayNumber(fullStart);
  final double _warpedStart = dateFocus?.warpedDistanceTo(fullStart) ?? 0;
  final double _warpedSpan =
      (dateFocus?.warpedDistanceTo(fullEnd) ?? 0) -
      (dateFocus?.warpedDistanceTo(fullStart) ?? 0);

  /// Runs once per plotted point, so it counts calendar days through a UTC day
  /// number instead of building a local `DateTime` (a time-zone lookup) per
  /// point. UTC days also keep a DST day from rounding down to the day before.
  static int _calendarDayNumber(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;

  /// Distance from the left edge, 0 to [width], of [date]; dates outside
  /// [fullStart]–[fullEnd] fall outside 0 to [width].
  double xForDate(DateTime date, double width) {
    if (_spanDays <= 0 || width <= 0) return 0;
    final EChartDateFocus? focus = dateFocus;
    if (focus == null) {
      return (_calendarDayNumber(date) - _startDayNumber) / _spanDays * width;
    }
    return (focus.warpedDistanceTo(date) - _warpedStart) / _warpedSpan * width;
  }

  /// Whole days after [fullStart] at [x]; an [x] off either edge stops at that
  /// edge's day.
  int dayOffsetAtX(double x, double width) {
    if (_spanDays <= 0 || width <= 0) return 0;
    final double fraction = (x / width).clamp(0.0, 1.0);
    final EChartDateFocus? focus = dateFocus;
    if (focus == null) return (fraction * _spanDays).round();
    final DateTime date = focus.dateAtWarpedDistance(
      _warpedStart + fraction * _warpedSpan,
    );
    return math.max(
      0,
      math.min(_spanDays, _calendarDayNumber(date) - _startDayNumber),
    );
  }

  DateTime dateAtX(double x, double width) =>
      fullStart.shiftedByDays(dayOffsetAtX(x, width));

  @override
  bool operator ==(Object other) =>
      other is EChartScrubberDateAxis &&
      other.fullStart == fullStart &&
      other.fullEnd == fullEnd &&
      other.dateFocus == dateFocus;

  @override
  int get hashCode => Object.hash(fullStart, fullEnd, dateFocus);
}
