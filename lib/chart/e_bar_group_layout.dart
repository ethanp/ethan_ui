import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'e_chart_value_scale.dart';

/// One stacked piece of an [EBar], stamped with host identity [id].
class const EBarSegment<T extends Object>({
  required final T id,
  required final double value,
  required final Color color,
});

/// A bar whose [segments] stack bottom-up. One segment is a plain bar.
class const EBar<T extends Object>(final List<EBarSegment<T>> segments) {
  double get total => segments.fold(0, (sum, segment) => sum + segment.value);
}

/// Bars side by side over one category [label].
class const EBarGroup<T extends Object>({
  required final String label,
  required final List<EBar<T>> bars,
});

/// A segment's rectangle in plot space.
class const EPlacedBarSegment<T extends Object>({
  required final EBarSegment<T> segment,
  required final Rect rect,
  required final Rect barRect,
});

/// Where each group, bar, and segment of an [EBarGroupChart] sits.
///
/// Groups split the plot width evenly. Inside a group, bars fill
/// [_barFillOfGroup] of the slot, so groups stay visibly apart.
///
/// [leftPadding] is kept free on the right too, for the repeated value axis.
class EBarGroupLayout<T extends Object>({
  required final Size size,
  required final List<EBarGroup<T>> groups,
  required final EChartValueScale valueScale,
  final double leftPadding = 36,
  final double topPadding = 8,
  final double bottomPadding = 22,
}) {
  static const _barFillOfGroup = 0.78;
  static const _gapBetweenBars = 1.0;

  late final double left = leftPadding;
  late final double right = size.width - leftPadding;
  late final double top = topPadding;
  late final double bottom = size.height - bottomPadding;
  late final double width = math.max(0.0, right - left);
  late final double height = math.max(0.0, bottom - top);
  late final double groupWidth = groups.isEmpty ? 0 : width / groups.length;
  late final List<EPlacedBarSegment<T>> placedSegments = _placeSegments();

  double groupCenterX(int groupIndex) => left + groupWidth * (groupIndex + 0.5);

  double yForValue(double value) =>
      bottom - valueScale.fractionFromBottom(value) * height;

  /// Segment under [local], or the vertically nearest one in the bar under
  /// it. Null outside every bar's column.
  EPlacedBarSegment<T>? segmentNear(Offset local) {
    EPlacedBarSegment<T>? nearestSegment;
    var nearestDistance = double.infinity;
    for (final placedSegment in placedSegments) {
      final barRect = placedSegment.barRect;
      if (local.dx < barRect.left || local.dx > barRect.right) continue;
      final rect = placedSegment.rect;
      final verticalDistance = local.dy < rect.top
          ? rect.top - local.dy
          : math.max(0.0, local.dy - rect.bottom);
      if (verticalDistance >= nearestDistance) continue;
      nearestDistance = verticalDistance;
      nearestSegment = placedSegment;
    }
    return nearestSegment;
  }

  List<EPlacedBarSegment<T>> _placeSegments() {
    final placed = <EPlacedBarSegment<T>>[];
    for (var groupIndex = 0; groupIndex < groups.length; groupIndex++) {
      final bars = groups[groupIndex].bars;
      if (bars.isEmpty) continue;
      final barsWidth = groupWidth * _barFillOfGroup;
      final barWidth = math.max(
        1.0,
        (barsWidth - _gapBetweenBars * (bars.length - 1)) / bars.length,
      );
      var barLeft = groupCenterX(groupIndex) - barsWidth / 2;
      for (final bar in bars) {
        final barRect = Rect.fromLTRB(
          barLeft,
          yForValue(bar.total),
          barLeft + barWidth,
          bottom,
        );
        var stackedValue = 0.0;
        for (final segment in bar.segments) {
          if (segment.value <= 0) continue;
          placed.add(
            EPlacedBarSegment(
              segment: segment,
              barRect: barRect,
              rect: Rect.fromLTRB(
                barRect.left,
                yForValue(stackedValue + segment.value),
                barRect.right,
                yForValue(stackedValue),
              ),
            ),
          );
          stackedValue += segment.value;
        }
        barLeft += barWidth + _gapBetweenBars;
      }
    }
    return placed;
  }
}
