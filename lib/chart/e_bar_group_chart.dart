import 'dart:math' as math;

import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/e_chart_axis.dart';
import '../theme/e_colors.dart';
import 'e_bar_group_layout.dart';
import 'e_chart_glaze.dart';
import 'e_chart_value_scale.dart';

/// Category bar chart: each [EBarGroup] is a label with bars side by side,
/// and each bar stacks its segments. The value axis is drawn on both sides,
/// each [leftPadding] wide.
///
/// Hovering (mouse) or tapping (touch) focuses the nearest segment in that
/// bar's column: it is outlined, the rest dim, and
/// [onFocusedSegmentChanged] gets its id. Tapping it again, or the mouse
/// leaving, clears focus (null).
class const EBarGroupChart<T extends Object>({
  super.key,
  required final List<EBarGroup<T>> groups,
  required final EChartValueScale valueScale,
  final void Function(T? segmentId)? onFocusedSegmentChanged,
  final String Function(double value)? formatTick,
  final double leftPadding = 36,
}) extends StatefulWidget {
  @override
  State<EBarGroupChart<T>> createState() => _EBarGroupChartState<T>();
}

class _EBarGroupChartState<T extends Object>()
    extends State<EBarGroupChart<T>> {
  T? _focusedSegmentId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = EBarGroupLayout<T>(
          size: Size(constraints.maxWidth, constraints.maxHeight),
          groups: widget.groups,
          valueScale: widget.valueScale,
          leftPadding: widget.leftPadding,
          bottomPadding: _groupLabelBand,
        );
        return MouseRegion(
          onHover: (event) =>
              _focus(layout.segmentNear(event.localPosition)?.segment.id),
          onExit: (_) => _focus(null),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) => _toggleFocus(
              layout.segmentNear(details.localPosition)?.segment.id,
            ),
            child: CustomPaint(
              size: Size(constraints.maxWidth, constraints.maxHeight),
              painter: _EBarGroupPainter<T>(
                layout: layout,
                focusedSegmentId: _focusedSegmentId,
                formatTick: widget.formatTick ?? widget.valueScale.caption,
              ),
            ),
          ),
        );
      },
    );
  }

  /// Room under the baseline for the tallest group label (emoji included),
  /// so labels are never clipped.
  double get _groupLabelBand {
    final tallestLabel = widget.groups.fold(0.0, (tallest, group) {
      final labelPainter = _EBarGroupPainter.axisLabelPainter(group.label);
      return math.max(tallest, labelPainter.height);
    });
    return _EBarGroupPainter.groupLabelTopGap + tallestLabel + 2;
  }

  void _toggleFocus(T? segmentId) =>
      _focus(segmentId == _focusedSegmentId ? null : segmentId);

  void _focus(T? segmentId) {
    if (segmentId == _focusedSegmentId) return;
    setState(() => _focusedSegmentId = segmentId);
    widget.onFocusedSegmentChanged?.call(segmentId);
  }
}

class const _EBarGroupPainter<T extends Object>({
  required final EBarGroupLayout<T> layout,
  required final T? focusedSegmentId,
  required final String Function(double value) formatTick,
}) extends CustomPainter {
  static const _dimmedAlpha = 0.3;
  static const _minLabelGap = 8.0;
  static const _valueCaptionGap = 6.0;
  static const groupLabelTopGap = 5.0;

  static TextPainter axisLabelPainter(String label) => TextPainter(
    text: TextSpan(text: label, style: EChartAxis.tickLabel),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    _paintValueGridAndTicks(canvas);
    _paintSegmentsDimmingAllButFocused(canvas);
    _paintBaseline(canvas);
    _paintGroupLabelsSkippingOverlaps(canvas);
  }

  void _paintValueGridAndTicks(Canvas canvas) {
    final gridPaint = Paint()
      ..color = EChartAxis.gridLine
      ..strokeWidth = 1;
    for (final tick in layout.valueScale.ticks) {
      final tickY = layout.yForValue(tick);
      if (tick != layout.valueScale.min) {
        canvas.drawLine(
          Offset(layout.left, tickY),
          Offset(layout.right, tickY),
          gridPaint,
        );
      }
      final tickPainter = axisLabelPainter(formatTick(tick));
      final captionTop = tickY - tickPainter.height / 2;
      tickPainter.paint(
        canvas,
        Offset(layout.left - tickPainter.width - _valueCaptionGap, captionTop),
      );
      tickPainter.paint(
        canvas,
        Offset(layout.right + _valueCaptionGap, captionTop),
      );
    }
  }

  void _paintSegmentsDimmingAllButFocused(Canvas canvas) {
    EPlacedBarSegment<T>? focusedSegment;
    for (final placedSegment in layout.placedSegments) {
      final isFocused = placedSegment.segment.id == focusedSegmentId;
      if (isFocused) focusedSegment = placedSegment;
      final segmentColor = placedSegment.segment.color;
      EChartGlaze.paintBarSegment(
        canvas,
        placedSegment.rect,
        focusedSegmentId == null || isFocused
            ? segmentColor
            : segmentColor.withValues(alpha: _dimmedAlpha),
        capsBar:
            (placedSegment.rect.top - placedSegment.barRect.top).abs() < 0.5,
      );
    }
    if (focusedSegment == null) return;
    canvas.drawRect(
      focusedSegment.rect,
      Paint()
        ..color = EColors.textPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  void _paintBaseline(Canvas canvas) {
    canvas.drawLine(
      Offset(layout.left, layout.bottom),
      Offset(layout.right, layout.bottom),
      Paint()
        ..color = EChartAxis.plotEdge
        ..strokeWidth = 1,
    );
  }

  /// Every group gets a label when they fit; otherwise every Nth, always
  /// including the last group so the most recent category is named.
  void _paintGroupLabelsSkippingOverlaps(Canvas canvas) {
    final groups = layout.groups;
    if (groups.isEmpty) return;
    final widestLabel = groups
        .mapL((group) => group.label)
        .widestLaidOutWidth(EChartAxis.tickLabel);
    final labelStride = math.max(
      1,
      ((widestLabel + _minLabelGap) / layout.groupWidth).ceil(),
    );
    final lastIndex = groups.length - 1;
    for (var groupIndex = 0; groupIndex < groups.length; groupIndex++) {
      if ((lastIndex - groupIndex) % labelStride != 0) continue;
      final labelPainter = axisLabelPainter(groups[groupIndex].label);
      final centerX = layout.groupCenterX(groupIndex);
      labelPainter.paint(
        canvas,
        Offset(
          (centerX - labelPainter.width / 2).clamp(
            0.0,
            layout.right - labelPainter.width,
          ),
          layout.bottom + groupLabelTopGap,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EBarGroupPainter<T> oldDelegate) {
    return !identical(layout.groups, oldDelegate.layout.groups) ||
        layout.valueScale != oldDelegate.layout.valueScale ||
        layout.width != oldDelegate.layout.width ||
        layout.height != oldDelegate.layout.height ||
        focusedSegmentId != oldDelegate.focusedSegmentId;
  }
}
