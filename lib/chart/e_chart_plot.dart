import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../theme/e_chart_date_scale.dart';
import 'e_chart_date_focus.dart';
import 'e_chart_value_scale.dart';

/// The rectangle where dates run left-to-right and values run up.
///
/// The right padding matches [leftPadding] unless given, which leaves room for
/// the value captions that [EChartChrome] repeats on the right.
class EChartPlot({
  required Size size,
  required final DateTime start,
  required final DateTime end,
  required final EChartValueScale valueScale,
  final double leftPadding = 36,
  double? rightPadding,
  final double topPadding = 8,
  final double bottomPadding = 22,
  final EChartDateFocus? dateFocus,
}) {
  this {
    left = leftPadding;
    right = size.width - (rightPadding ?? leftPadding);
    top = topPadding;
    bottom = size.height - bottomPadding;
    width = right - left;
    height = bottom - top;
    _dateRangeSeconds = end.difference(start).inSeconds.toDouble();
    dateScale = EChartDateScale(start: start, end: end, plotWidth: width);
  }

  late final double left;
  late final double right;
  late final double top;
  late final double bottom;
  late final double width;
  late final double height;
  late final double _dateRangeSeconds;
  late final EChartDateScale dateScale;

  /// Where [date] falls along the plot's width. Evenly by time unless a
  /// [dateFocus] spreads the dates around its own date wider than the rest.
  double xForDate(DateTime date) {
    if (_dateRangeSeconds == 0) return left + width / 2;
    final focus = dateFocus;
    if (focus == null) {
      return left +
          (date.difference(start).inSeconds / _dateRangeSeconds) * width;
    }
    final double warpedStart = focus.warpedDistanceTo(start);
    final double warpedSpan = focus.warpedDistanceTo(end) - warpedStart;
    return left +
        ((focus.warpedDistanceTo(date) - warpedStart) / warpedSpan) * width;
  }

  DateTime dateForX(double x) {
    if (width == 0) return start;
    final fraction = ((x - left) / width).clamp(0.0, 1.0);
    final focus = dateFocus;
    if (focus == null) {
      return start.add(
        Duration(seconds: (fraction * _dateRangeSeconds).round()),
      );
    }
    final double warpedStart = focus.warpedDistanceTo(start);
    final double warpedSpan = focus.warpedDistanceTo(end) - warpedStart;
    return focus.dateAtWarpedDistance(warpedStart + fraction * warpedSpan);
  }

  double yForValue(double value) {
    return bottom - valueScale.fractionFromBottom(value) * height;
  }

  double valueForY(double y) {
    if (height == 0) return valueScale.min;
    final fraction = ((bottom - y) / height).clamp(0.0, 1.0);
    return valueScale.min + fraction * (valueScale.max - valueScale.min);
  }

  /// Filled bar from [start] to exclusive [until], sitting on the baseline.
  Rect barSpan({
    required DateTime start,
    required DateTime until,
    required double value,
  }) {
    final spanLeft = xForDate(start);
    final spanRight = xForDate(until);
    final spanWidth = spanRight - spanLeft;
    final gap = math.min(2.0, math.max(0.0, spanWidth) * 0.12);
    final barLeft = spanLeft + gap / 2;
    final barRight = math.max(barLeft + 1, spanRight - gap / 2);
    final barHeight = math.max(2.0, bottom - yForValue(value));
    return Rect.fromLTRB(barLeft, bottom - barHeight, barRight, bottom);
  }

  bool contains(Offset local) {
    return local.dx >= left &&
        local.dx <= right &&
        local.dy >= top &&
        local.dy <= bottom;
  }

  List<double> yearBoundaryXs() {
    if (start.year == end.year) return const [];
    return [
      for (var year = start.year + 1; year <= end.year; year++)
        xForDate(DateTime(year)),
    ];
  }
}
