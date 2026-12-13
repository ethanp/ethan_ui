import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/e_chart_date_scale.dart';
import '../theme/e_colors.dart';
import 'e_chart_scrubber_date_axis.dart';
import 'e_chart_visible_range.dart';
import 'e_chart_visible_range_scrubber.dart';

class const EChartAllTimeRangeSample({
  required final DateTime date,
  required final double value,
});

class const EChartAllTimeRangeLine({
  required final List<EChartAllTimeRangeSample> samples,
  required final Color color,
});

class const EChartAllTimeRangeBarSegment({
  required final double value,
  required final Color color,
});

class const EChartAllTimeRangeBar({
  required final DateTime start,
  required final DateTime end,
  required final List<EChartAllTimeRangeBarSegment> segments,
});

class const EChartAllTimeRangeScrubber({
  final List<EChartAllTimeRangeSample> samples = const [],
  final List<EChartAllTimeRangeLine> lines = const [],
  final List<EChartAllTimeRangeBar> bars = const [],
  final DateTime? rangeStart,
  final DateTime? rangeEnd,
  required final EChartVisibleRange visible,
  required final ValueChanged<EChartVisibleRange> onVisibleRangeChanged,
  final Color lineColor = EColors.chartMeasureGold,
  final Color? windowColor,
  final double height = 56,
  final EChartScrubberDateSpacing dateSpacing =
      EChartScrubberDateSpacing.evenlySpaced,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final fullStart = (rangeStart ?? _earliestDate())?.startOfDay;
    final fullEnd = (rangeEnd ?? _latestDate())?.startOfDay;
    if (fullStart == null || fullEnd == null) return const SizedBox.shrink();
    final drawnLines = [
      if (samples.length >= 2)
        EChartAllTimeRangeLine(samples: samples, color: lineColor),
      ...lines,
    ];
    return EChartVisibleRangeScrubber(
      fullStart: fullStart,
      fullEnd: fullEnd,
      visible: visible,
      onVisibleRangeChanged: onVisibleRangeChanged,
      dateSpacing: dateSpacing,
      windowColor: windowColor ?? lineColor,
      height: height,
      semanticLabel:
          'Available ${EChartDateScale.daySpan(start: fullStart, end: fullEnd, rangeStart: fullStart, rangeEnd: fullEnd)}. '
          'Current ${EChartDateScale.daySpan(start: visible.start, end: visible.end, rangeStart: fullStart, rangeEnd: fullEnd)}.',
      plotOnAxis: (dateAxis) =>
          _AllTimeRangePlot(dateAxis: dateAxis, lines: drawnLines, bars: bars),
    );
  }

  /// Raw dates compare in the same order as their days, so only the winner
  /// pays for [DateTimeExtensions.startOfDay].
  DateTime? _earliestDate() {
    DateTime? earliest;
    void consider(DateTime date) {
      if (earliest == null || date.isBefore(earliest!)) earliest = date;
    }

    for (final sample in samples) {
      consider(sample.date);
    }
    for (final line in lines) {
      for (final sample in line.samples) {
        consider(sample.date);
      }
    }
    for (final bar in bars) {
      consider(bar.start);
    }
    return earliest;
  }

  DateTime? _latestDate() {
    DateTime? latest;
    void consider(DateTime date) {
      if (latest == null || date.isAfter(latest!)) latest = date;
    }

    for (final sample in samples) {
      consider(sample.date);
    }
    for (final line in lines) {
      for (final sample in line.samples) {
        consider(sample.date);
      }
    }
    for (final bar in bars) {
      consider(bar.end);
    }
    return latest;
  }
}

class _AllTimeRangePlot({
  required final EChartScrubberDateAxis dateAxis,
  required final List<EChartAllTimeRangeLine> lines,
  required final List<EChartAllTimeRangeBar> bars,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    for (final line in lines) {
      _paintLine(canvas, size, line);
    }
    _paintBars(canvas, size);
  }

  void _paintLine(Canvas canvas, Size size, EChartAllTimeRangeLine line) {
    if (line.samples.length < 2) return;
    var peak = 0.0;
    for (final sample in line.samples) {
      if (sample.value > peak) peak = sample.value;
    }
    if (peak <= 0) return;

    final path = Path();
    for (var index = 0; index < line.samples.length; index++) {
      final sample = line.samples[index];
      final x = dateAxis.xForDate(sample.date, size.width);
      final y = _yForValue(sample.value, peak, size.height);
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, _stroke(line.color));
  }

  void _paintBars(Canvas canvas, Size size) {
    var peak = 0.0;
    for (final bar in bars) {
      final total = _barTotal(bar);
      if (total > peak) peak = total;
    }
    if (peak <= 0) return;

    for (final bar in bars) {
      final total = _barTotal(bar);
      if (total <= 0) continue;
      final barHeight = total / peak * (size.height - 6);
      final double barLeft = dateAxis.xForDate(bar.start, size.width);
      final double barSpanRight = dateAxis.xForDate(bar.end, size.width);
      final rect = Rect.fromLTRB(
        barLeft,
        size.height - 3 - barHeight,
        barSpanRight - barLeft > 1.5 ? barSpanRight - 0.5 : barLeft + 1,
        size.height - 3,
      );
      var segmentTop = rect.bottom;
      for (final segment in bar.segments) {
        if (segment.value <= 0) continue;
        final segmentHeight = segment.value / total * rect.height;
        segmentTop -= segmentHeight;
        canvas.drawRect(
          Rect.fromLTRB(
            rect.left,
            segmentTop,
            rect.right,
            segmentTop + segmentHeight,
          ),
          Paint()..color = segment.color,
        );
      }
    }
  }

  double _barTotal(EChartAllTimeRangeBar bar) {
    var total = 0.0;
    for (final segment in bar.segments) {
      total += segment.value;
    }
    return total;
  }

  double _yForValue(double value, double peak, double height) {
    return height - 3 - (value / peak) * (height - 6);
  }

  Paint _stroke(Color color) {
    return Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
  }

  @override
  bool shouldRepaint(covariant _AllTimeRangePlot oldDelegate) {
    if (oldDelegate.dateAxis != dateAxis ||
        oldDelegate.lines.length != lines.length ||
        oldDelegate.bars.length != bars.length) {
      return true;
    }
    for (var index = 0; index < lines.length; index++) {
      final line = lines[index];
      final previous = oldDelegate.lines[index];
      if (!identical(line.samples, previous.samples) ||
          line.color != previous.color) {
        return true;
      }
    }
    for (var index = 0; index < bars.length; index++) {
      if (!identical(bars[index], oldDelegate.bars[index])) return true;
    }
    return false;
  }
}
