import 'dart:math' as math;

import 'package:ethan_utils/ethan_utils.dart';

import 'e_chart_axis.dart';

enum _DateTickCadence() {
  hour,
  day,
  week,
  month,
  quarter,
  year,
}

/// Date ticks spaced by the finest cadence that still stays ~70px apart.
class EChartDateScale({
  required final DateTime start,
  required final DateTime end,
  required final double plotWidth,
}) {
  static const _monthNames = [
    '',
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  late final DateTime _rangeStart = start.startOfDay;
  late final DateTime _rangeEnd = end.startOfDay;
  late final _DateTickCadence _cadence = _cadenceForRange();
  late final List<DateTime> tickDays = _computeTickDays();
  late final Set<DateTime> tickDaySet = tickDays.toSet();

  bool containsDay(DateTime date) => tickDaySet.contains(date.startOfDay);

  String caption(DateTime date) {
    return switch (_cadence) {
      _DateTickCadence.hour => date.clockTime(),
      _DateTickCadence.year => '${date.year}',
      _DateTickCadence.month || _DateTickCadence.quarter => _monthCaption(date),
      _DateTickCadence.day || _DateTickCadence.week => _dayCaption(date),
    };
  }

  int get _tickCount =>
      math.max(3, (plotWidth / EChartAxis.minPxPerLabel).round());

  _DateTickCadence _cadenceForRange() {
    if (end.difference(start) < const Duration(days: 1)) {
      return _DateTickCadence.hour;
    }
    final spanDays = _rangeEnd.difference(_rangeStart).inDays;
    if (spanDays <= 0) return _DateTickCadence.day;
    if (spanDays + 1 <= _tickCount) return _DateTickCadence.day;
    if (_weekStartTicks().length <= _tickCount) return _DateTickCadence.week;
    if (_monthStartTicks().length <= _tickCount) return _DateTickCadence.month;
    if (_quarterMonthTicks().length <= _tickCount) {
      return _DateTickCadence.quarter;
    }
    return _DateTickCadence.year;
  }

  List<DateTime> _computeTickDays() {
    return switch (_cadence) {
      _DateTickCadence.hour => [_rangeStart],
      _DateTickCadence.day => _stepDayTicks(),
      _DateTickCadence.week => _weekStartTicks(),
      _DateTickCadence.month => _monthStartTicks(),
      _DateTickCadence.quarter => _quarterMonthTicks(),
      _DateTickCadence.year => _evenlySteppedYearTicks(),
    };
  }

  List<DateTime> _stepDayTicks() {
    final spanDays = _rangeEnd.difference(_rangeStart).inDays;
    final stepDays = math.max(1, (spanDays / _tickCount).round());
    final ticks = <DateTime>[_rangeStart];
    var cursor = _rangeStart.shiftedByDays(stepDays);
    final minGap = stepDays ~/ 2;
    while (cursor.isBefore(_rangeEnd.shiftedByDays(-minGap))) {
      ticks.add(cursor);
      cursor = cursor.shiftedByDays(stepDays);
    }
    ticks.add(_rangeEnd);
    return ticks;
  }

  List<DateTime> _weekStartTicks() {
    var cursor = _rangeStart.shiftedByDays(-(_rangeStart.weekday - 1));
    if (cursor.isBefore(_rangeStart)) cursor = cursor.shiftedByDays(7);
    final ticks = <DateTime>[];
    while (!cursor.isAfter(_rangeEnd)) {
      ticks.add(cursor);
      cursor = cursor.shiftedByDays(7);
    }
    return ticks;
  }

  List<DateTime> _monthStartTicks() {
    var cursor = DateTime(_rangeStart.year, _rangeStart.month);
    if (cursor.isBefore(_rangeStart)) {
      cursor = DateTime(cursor.year, cursor.month + 1);
    }
    final ticks = <DateTime>[];
    while (!cursor.isAfter(_rangeEnd)) {
      ticks.add(cursor);
      cursor = DateTime(cursor.year, cursor.month + 1);
    }
    return ticks;
  }

  List<DateTime> _januaryYearTicks() {
    var cursor = DateTime(_rangeStart.year);
    if (cursor.isBefore(_rangeStart)) cursor = DateTime(cursor.year + 1);
    final ticks = <DateTime>[];
    while (!cursor.isAfter(_rangeEnd)) {
      ticks.add(cursor);
      cursor = DateTime(cursor.year + 1);
    }
    return ticks;
  }

  List<DateTime> _quarterMonthTicks() {
    final quarterStartMonth = ((_rangeStart.month - 1) ~/ 3) * 3 + 1;
    var cursor = DateTime(_rangeStart.year, quarterStartMonth);
    if (cursor.isBefore(_rangeStart)) {
      cursor = DateTime(cursor.year, cursor.month + 3);
    }
    final ticks = <DateTime>[];
    while (!cursor.isAfter(_rangeEnd)) {
      ticks.add(cursor);
      cursor = DateTime(cursor.year, cursor.month + 3);
    }
    return ticks;
  }

  /// Every year, or every second, third and so on when there are too many to
  /// label. The step is the same throughout, so a gap never reads as a missing
  /// year, and counting back from the newest keeps that one labeled.
  List<DateTime> _evenlySteppedYearTicks() {
    final List<DateTime> januaries = _januaryYearTicks();
    final int yearStep = math.max(1, (januaries.length / _tickCount).ceil());
    return [
      for (var index = 0; index < januaries.length; index++)
        if ((januaries.length - 1 - index) % yearStep == 0) januaries[index],
    ];
  }

  String _monthCaption(DateTime date) {
    final month = _monthNames[date.month];
    if (_rangeStart.year == _rangeEnd.year) return month;
    return '$month ${date.year % 100}';
  }

  String _dayCaption(DateTime date) =>
      dayCaption(date, rangeStart: _rangeStart, rangeEnd: _rangeEnd);

  static String dayCaption(
    DateTime date, {
    required DateTime rangeStart,
    required DateTime rangeEnd,
  }) {
    final monthDay = '${date.month}/${date.day}';
    if (rangeStart.year == rangeEnd.year) return monthDay;
    return '$monthDay/${(date.year % 100).toString().padLeft(2, '0')}';
  }

  static String daySpan({
    required DateTime start,
    required DateTime end,
    required DateTime rangeStart,
    required DateTime rangeEnd,
  }) =>
      '${dayCaption(start, rangeStart: rangeStart, rangeEnd: rangeEnd)} – '
      '${dayCaption(end, rangeStart: rangeStart, rangeEnd: rangeEnd)}';
}
