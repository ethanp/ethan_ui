import 'dart:math' as math;

import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/e_chart_axis.dart';
import '../theme/e_chart_date_scale.dart';
import '../theme/e_colors.dart';
import 'e_chart_date_focus.dart';
import 'e_chart_scrubber_date_axis.dart';
import 'e_chart_visible_range.dart';

enum _RangeScrubberGrab() {
  startHandle,
  endHandle,
  visiblePane,
}

/// How a range scrubber spreads the dates of its full range across its width.
enum EChartScrubberDateSpacing() {
  /// Every day gets the same width.
  evenlySpaced,

  /// The visible range and the days around it get most of the width, and
  /// days farther away are squeezed together, so a month stays easy to grab
  /// in decades of history. The magnified stretch follows the window: it
  /// holds still while a handle or the window is being dragged, then glides
  /// to the window's new place.
  magnifiedAroundVisibleRange,
}

/// All-time plot with a draggable visible window. [plotOnAxis] builds the
/// painter that draws the miniature across [fullStart]–[fullEnd] on the given
/// date axis; the window is the shared selected range.
class const EChartVisibleRangeScrubber({
  required final DateTime fullStart,
  required final DateTime fullEnd,
  required final EChartVisibleRange visible,
  required final ValueChanged<EChartVisibleRange> onVisibleRangeChanged,
  required final CustomPainter Function(EChartScrubberDateAxis dateAxis)
  plotOnAxis,
  final EChartScrubberDateSpacing dateSpacing =
      EChartScrubberDateSpacing.evenlySpaced,
  final Color windowColor = EColors.chartMeasureGold,
  final double height = 56,
  final String? semanticLabel,
}) extends StatefulWidget {
  @override
  State<EChartVisibleRangeScrubber> createState() =>
      _EChartVisibleRangeScrubberState();
}

class _EChartVisibleRangeScrubberState()
    extends State<EChartVisibleRangeScrubber>
    with SingleTickerProviderStateMixin {
  static const _handleReachIntoWindowPx = 36.0;
  static const _lensSlideDuration = Duration(milliseconds: 260);

  late final AnimationController _lensSlide = AnimationController(
    vsync: this,
    duration: _lensSlideDuration,
  );
  late EChartDateFocus _lensSlideFrom = _focusOnVisibleRange;
  late EChartDateFocus _lensSlideTo = _lensSlideFrom;

  _RangeScrubberGrab? _grab;
  EChartVisibleRange? _rangeAtGrab;
  double _xAtGrab = 0;

  @override
  void didUpdateWidget(EChartVisibleRangeScrubber oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_grab == null) _slideLensToVisibleRange();
  }

  @override
  void dispose() {
    _lensSlide.dispose();
    super.dispose();
  }

  DateTime get _axisStart => widget.fullStart.startOfDay;

  DateTime get _axisEnd => widget.fullEnd.startOfDay;

  /// Centered on the window. A window edge always sits ln 3 of the way out
  /// from the center in the lens's own units, so every window size keeps a
  /// grabbable share of the width.
  EChartDateFocus get _focusOnVisibleRange {
    final DateTime windowStart = widget.visible.start.startOfDay;
    final Duration windowSpan = widget.visible.end.startOfDay.difference(
      windowStart,
    );
    return EChartDateFocus(
      date: windowStart.add(windowSpan ~/ 2),
      nearSpan: Duration(
        seconds: math.max(Duration.secondsPerDay, windowSpan.inSeconds ~/ 4),
      ),
    );
  }

  EChartDateFocus get _currentLens => _lensSlideFrom.movedToward(
    _lensSlideTo,
    Curves.easeInOutCubic.transform(_lensSlide.value),
  );

  EChartScrubberDateAxis get _dateAxis => EChartScrubberDateAxis(
    fullStart: _axisStart,
    fullEnd: _axisEnd,
    dateFocus: widget.dateSpacing == EChartScrubberDateSpacing.evenlySpaced
        ? null
        : _currentLens,
  );

  void _slideLensToVisibleRange() {
    if (widget.dateSpacing == EChartScrubberDateSpacing.evenlySpaced) return;
    final EChartDateFocus target = _focusOnVisibleRange;
    if (target == _lensSlideTo) return;
    _lensSlideFrom = _currentLens;
    _lensSlideTo = target;
    _lensSlide.forward(from: 0);
  }

  void _holdLensStill() {
    final EChartDateFocus lensNow = _currentLens;
    _lensSlide.stop();
    _lensSlideFrom = lensNow;
    _lensSlideTo = lensNow;
    _lensSlide.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          widget.semanticLabel ??
          'Available ${EChartDateScale.daySpan(start: _axisStart, end: _axisEnd, rangeStart: _axisStart, rangeEnd: _axisEnd)}. '
              'Current ${EChartDateScale.daySpan(start: widget.visible.start, end: widget.visible.end, rangeStart: _axisStart, rangeEnd: _axisEnd)}.',
      child: AnimatedBuilder(
        animation: _lensSlide,
        builder: (context, _) {
          final EChartScrubberDateAxis dateAxis = _dateAxis;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [_track(dateAxis), _fullRangeCaptions(dateAxis)],
          );
        },
      ),
    );
  }

  Widget _track(EChartScrubberDateAxis dateAxis) {
    return SizedBox(
      key: const ValueKey('range-scrubber-track'),
      height: widget.height,
      width: double.infinity,
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          _ScrubberHorizontalDragRecognizer:
              GestureRecognizerFactoryWithHandlers<
                _ScrubberHorizontalDragRecognizer
              >(_ScrubberHorizontalDragRecognizer.new, (recognizer) {
                recognizer
                  ..onStart = _beginDrag
                  ..onUpdate = _updateDrag
                  ..onCancel = _endDrag
                  ..onEnd = (_) => _endDrag();
              }),
        },
        child: CustomPaint(
          painter: _ScrubberTrackBackdrop(plot: widget.plotOnAxis(dateAxis)),
          foregroundPainter: _VisibleRangeWindowPainter(
            dateAxis: dateAxis,
            visible: widget.visible,
            windowColor: widget.windowColor,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }

  Widget _fullRangeCaptions(EChartScrubberDateAxis dateAxis) {
    return SizedBox(
      height: _FullRangeCaptions.bandHeight,
      width: double.infinity,
      child: CustomPaint(
        painter: _FullRangeCaptions(dateAxis: dateAxis),
        child: const SizedBox.expand(),
      ),
    );
  }

  void _beginDrag(DragStartDetails details) {
    _holdLensStill();
    final double width = context.size?.width ?? 0;
    _grab = _grabAt(details.localPosition.dx, width);
    _rangeAtGrab = widget.visible;
    _xAtGrab = details.localPosition.dx;
  }

  void _endDrag() {
    _grab = null;
    _slideLensToVisibleRange();
  }

  void _updateDrag(DragUpdateDetails details) {
    final _RangeScrubberGrab? grab = _grab;
    final EChartVisibleRange? origin = _rangeAtGrab;
    final double width = context.size?.width ?? 0;
    if (grab == null || origin == null || width <= 0) return;

    final EChartScrubberDateAxis dateAxis = _dateAxis;
    final double x = details.localPosition.dx;
    switch (grab) {
      case _RangeScrubberGrab.startHandle:
        widget.onVisibleRangeChanged(
          origin.withStart(
            dateAxis.dateAtX(x, width),
            earliest: _axisStart,
            latest: _axisEnd,
          ),
        );
      case _RangeScrubberGrab.endHandle:
        widget.onVisibleRangeChanged(
          origin.withEnd(
            dateAxis.dateAtX(x, width),
            earliest: _axisStart,
            latest: _axisEnd,
          ),
        );
      case _RangeScrubberGrab.visiblePane:
        widget.onVisibleRangeChanged(
          origin.shiftedByDays(
            dateAxis.dayOffsetAtX(x, width) -
                dateAxis.dayOffsetAtX(_xAtGrab, width),
            earliest: _axisStart,
            latest: _axisEnd,
          ),
        );
    }
  }

  /// Touches outside the window always grab the nearer handle. Inside, each
  /// handle reaches up to a third of the window so a narrow window can still
  /// be panned from its middle.
  _RangeScrubberGrab _grabAt(double x, double width) {
    final EChartScrubberDateAxis dateAxis = _dateAxis;
    final double left = dateAxis.xForDate(
      widget.visible.start.startOfDay,
      width,
    );
    final double right = dateAxis.xForDate(
      widget.visible.end.startOfDay,
      width,
    );
    final double handleReach = math.min(
      _handleReachIntoWindowPx,
      (right - left) / 3,
    );
    if (x <= left + handleReach) return _RangeScrubberGrab.startHandle;
    if (x >= right - handleReach) return _RangeScrubberGrab.endHandle;
    return _RangeScrubberGrab.visiblePane;
  }
}

class _ScrubberHorizontalDragRecognizer()
    extends HorizontalDragGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

abstract final class _ScrubberMarks() {
  static const plotCornerRadius = 4.0;
  static const handleCornerRadius = 2.0;
  static const outsideWindowShade = Color(0x99000000);
}

class _ScrubberTrackBackdrop({required final CustomPainter plot})
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final plotRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(_ScrubberMarks.plotCornerRadius),
    );
    canvas.save();
    canvas.clipRRect(plotRect);
    canvas.drawRRect(plotRect, Paint()..color = EColors.surfaceInset);
    plot.paint(canvas, size);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScrubberTrackBackdrop oldDelegate) {
    if (plot.runtimeType != oldDelegate.plot.runtimeType) return true;
    return plot.shouldRepaint(oldDelegate.plot);
  }
}

class _VisibleRangeWindowPainter({
  required final EChartScrubberDateAxis dateAxis,
  required final EChartVisibleRange visible,
  required final Color windowColor,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final plotRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(_ScrubberMarks.plotCornerRadius),
    );
    canvas.save();
    canvas.clipRRect(plotRect);
    _paintVisibleWindow(canvas, size);
    canvas.restore();
  }

  void _paintVisibleWindow(Canvas canvas, Size size) {
    final left = dateAxis.xForDate(visible.start.startOfDay, size.width);
    final right = dateAxis
        .xForDate(visible.end.startOfDay, size.width)
        .clamp(left, size.width);
    final outside = Paint()..color = _ScrubberMarks.outsideWindowShade;
    if (left > 0) {
      canvas.drawRect(Rect.fromLTRB(0, 0, left, size.height), outside);
    }
    if (right < size.width) {
      canvas.drawRect(
        Rect.fromLTRB(right, 0, size.width, size.height),
        outside,
      );
    }

    canvas.drawRect(
      Rect.fromLTRB(left, 0, right, size.height),
      Paint()
        ..color = windowColor.withValues(alpha: 0.18)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRect(
      Rect.fromLTRB(left, 0, right, size.height),
      Paint()
        ..color = windowColor.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    final handle = Paint()..color = EColors.textPrimary;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(left, size.height / 2),
          width: 4,
          height: size.height - 8,
        ),
        const Radius.circular(_ScrubberMarks.handleCornerRadius),
      ),
      handle,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(right, size.height / 2),
          width: 4,
          height: size.height - 8,
        ),
        const Radius.circular(_ScrubberMarks.handleCornerRadius),
      ),
      handle,
    );
    _paintCurrentRange(canvas, size, left, right);
  }

  void _paintCurrentRange(Canvas canvas, Size size, double left, double right) {
    final caption = EChartDateScale.daySpan(
      start: visible.start,
      end: visible.end,
      rangeStart: dateAxis.fullStart,
      rangeEnd: dateAxis.fullEnd,
    );
    final textPainter = TextPainter(
      text: TextSpan(text: caption, style: EChartAxis.tickLabel),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final innerLeft = left + 8;
    final innerRight = right - 8;
    if (innerRight - innerLeft < textPainter.width) return;
    textPainter.paint(
      canvas,
      Offset(
        innerLeft + (innerRight - innerLeft - textPainter.width) / 2,
        (size.height - textPainter.height) / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _VisibleRangeWindowPainter oldDelegate) {
    return oldDelegate.visible != visible ||
        oldDelegate.windowColor != windowColor ||
        oldDelegate.dateAxis != dateAxis;
  }
}

/// The first and last dates under the track's two ends. On a magnified axis
/// the days in between are unevenly spread, so the years that fit are named
/// where they fall, newest first.
class _FullRangeCaptions({required final EChartScrubberDateAxis dateAxis})
    extends CustomPainter {
  static const bandHeight = 16.0;
  static const _minGapBetweenLabelsPx = 8.0;

  @override
  void paint(Canvas canvas, Size size) {
    final TextPainter startCaption = _laidOut(
      EChartDateScale.dayCaption(
        dateAxis.fullStart,
        rangeStart: dateAxis.fullStart,
        rangeEnd: dateAxis.fullEnd,
      ),
    );
    final TextPainter endCaption = _laidOut(
      EChartDateScale.dayCaption(
        dateAxis.fullEnd,
        rangeStart: dateAxis.fullStart,
        rangeEnd: dateAxis.fullEnd,
      ),
    );
    final Rect startBounds = _paint(canvas, size, startCaption, centerX: 0);
    final Rect endBounds = _paint(
      canvas,
      size,
      endCaption,
      centerX: size.width,
    );
    if (dateAxis.dateFocus == null) return;
    _paintYearLabels(canvas, size, taken: [startBounds, endBounds]);
  }

  void _paintYearLabels(Canvas canvas, Size size, {required List<Rect> taken}) {
    for (
      var year = dateAxis.fullEnd.year;
      year > dateAxis.fullStart.year;
      year--
    ) {
      final TextPainter yearLabel = _laidOut('$year');
      final Rect bounds = _boundsOf(
        yearLabel,
        size,
        centerX: dateAxis.xForDate(DateTime(year), size.width),
      );
      final Rect withGap = bounds.inflate(_minGapBetweenLabelsPx / 2);
      if (taken.any(
        (other) => other.inflate(_minGapBetweenLabelsPx / 2).overlaps(withGap),
      )) {
        continue;
      }
      yearLabel.paint(canvas, bounds.topLeft);
      taken.add(bounds);
    }
  }

  TextPainter _laidOut(String caption) => TextPainter(
    text: TextSpan(text: caption, style: EChartAxis.tickLabel),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  /// Where [caption] sits when centered on [centerX] without leaving the band.
  Rect _boundsOf(TextPainter caption, Size size, {required double centerX}) {
    final double left =
        centerX.clamp(caption.width / 2, size.width - caption.width / 2) -
        caption.width / 2;
    return Offset(left, (size.height - caption.height) / 2) & caption.size;
  }

  Rect _paint(
    Canvas canvas,
    Size size,
    TextPainter caption, {
    required double centerX,
  }) {
    final Rect bounds = _boundsOf(caption, size, centerX: centerX);
    caption.paint(canvas, bounds.topLeft);
    return bounds;
  }

  @override
  bool shouldRepaint(covariant _FullRangeCaptions oldDelegate) =>
      oldDelegate.dateAxis != dateAxis;
}
