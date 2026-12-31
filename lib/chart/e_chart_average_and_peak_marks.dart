import 'dart:math' as math;

import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

/// A dashed line at the average and a labeled dot at the maximum of a line that
/// is already placed on a canvas.
class EChartAverageAndPeakMarks({
  required final Rect plotArea,

  /// The charted line's points from left to right.
  required final List<Offset> line,
  required final Offset peak,
  required final String peakCaption,
  required final double averageY,
  required final String averageCaption,
  required final Color color,
}) {
  /// Free height the chart must leave above [plotArea] for the peak label,
  /// which sits over the dot even when the peak touches the top.
  static const heightAbovePlot = 20.0;

  static const _dotRadius = 3.0;
  static const _labelGap = 3.0;
  static const _dashLength = 4.0;
  static const _dashPeriod = 8.0;

  late final TextPainter _peakText = _label(
    peakCaption,
    EColors.textPrimary,
  );
  late final TextPainter _averageText = _label(
    averageCaption,
    EColors.textSecondary,
  );

  /// Nothing on the charted line is above its peak, so a label there never
  /// covers the line.
  late final Rect peakLabel =
      Offset(
        (peak.dx - _peakText.width / 2).clamp(
          plotArea.left,
          math.max(plotArea.left, plotArea.right - _peakText.width),
        ),
        peak.dy - _dotRadius - _labelGap - _peakText.height,
      ) &
      _peakText.size;

  /// Beside the dashed line, wherever the charted line runs furthest away.
  late final Rect averageLabel = _averageLabelSpots()
      .where((spot) => !spot.overlaps(peakLabel.inflate(_labelGap)))
      .maxBy(_clearanceFromLine);

  void paint(Canvas canvas) {
    _dashAverageAcrossPlot(canvas);
    canvas.drawCircle(peak, _dotRadius, Paint()..color = color);
    _paintLabel(canvas, _averageText, averageLabel);
    _paintLabel(canvas, _peakText, peakLabel);
  }

  void _dashAverageAcrossPlot(Canvas canvas) {
    final dash = Paint()
      ..color = color.withValues(alpha: 0.75)
      ..strokeWidth = 1;
    for (var x = plotArea.left; x < plotArea.right; x += _dashPeriod) {
      canvas.drawLine(
        Offset(x, averageY),
        Offset(math.min(x + _dashLength, plotArea.right), averageY),
        dash,
      );
    }
  }

  List<Rect> _averageLabelSpots() {
    const columns = 12;
    final size = _averageText.size;
    final firstLeft = plotArea.left + _labelGap;
    final travel = math.max(0.0, plotArea.width - 2 * _labelGap - size.width);
    final spots = [
      for (final top in [
        averageY - _labelGap - size.height,
        averageY + _labelGap,
      ])
        for (var column = 0; column <= columns; column++)
          Offset(firstLeft + travel * column / columns, top) & size,
    ];
    final insidePlot = spots.whereL(
      (spot) => spot.top >= plotArea.top && spot.bottom <= plotArea.bottom,
    );
    return insidePlot.isEmpty ? spots : insidePlot;
  }

  /// Vertical distance to the nearest part of the line over the label's width;
  /// zero when the line passes through the label.
  double _clearanceFromLine(Rect label) {
    var clearance = double.infinity;
    for (var index = 1; index < line.length; index++) {
      final start = line[index - 1];
      final end = line[index];
      if (end.dx < label.left || start.dx > label.right) continue;
      final yAtLabelEdges = [
        _yAlong(start, end, math.max(start.dx, label.left)),
        _yAlong(start, end, math.min(end.dx, label.right)),
      ];
      final above = label.top - yAtLabelEdges.max;
      final below = yAtLabelEdges.min - label.bottom;
      clearance = math.min(clearance, math.max(0, math.max(above, below)));
    }
    return clearance;
  }

  double _yAlong(Offset start, Offset end, double x) {
    if (end.dx <= start.dx) return end.dy;
    return start.dy +
        (end.dy - start.dy) * (x - start.dx) / (end.dx - start.dx);
  }

  /// The backing keeps the words readable over another line or, when there is no
  /// free spot, over the charted line.
  void _paintLabel(Canvas canvas, TextPainter text, Rect spot) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        spot.inflate(1.5),
        const Radius.circular(ELayout.radiusSm / 2),
      ),
      Paint()..color = EColors.surface.withValues(alpha: 0.75),
    );
    text.paint(canvas, spot.topLeft);
  }

  TextPainter _label(String words, Color color) => TextPainter(
    text: TextSpan(
      text: words,
      style: TextStyle(
        color: color,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ).inChartFont,
    ),
    textDirection: TextDirection.ltr,
  )..layout();
}
