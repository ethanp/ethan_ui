import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_text.dart';
import 'e_chart_glaze.dart';

/// One share of a whole. [label] (may span lines) is drawn on the slice.
class const EDonutSlice({
  required final double value,
  required final Color color,
  final String? label,
});

/// Share-of-whole ring, glazed ([EChartGlaze]).
///
/// A slice [EDonutSlice.label] sits centered on its slice when it fits in
/// the ring, in text that contrasts with the slice color. A label too big
/// for its slice sits just outside the ring at the slice's middle angle;
/// the ring then shrinks enough to keep those labels inside the box.
class const EDonut({
  required final List<EDonutSlice> slices,
  final double thickness = 22,
  final double gapRadians = 0.04,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _EDonutPainter(
        slices: slices,
        thickness: thickness,
        gapRadians: gapRadians,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _EDonutPainter({
  required final List<EDonutSlice> slices,
  required final double thickness,
  required final double gapRadians,
}) extends CustomPainter {
  static const _outsideLabelGap = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<double>(0, (sum, slice) => sum + slice.value);
    if (total <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final labelPainters = slices.map(_labelPainter).toList();
    final fullOuterRadius = math.min(size.width, size.height) / 2;
    final outsideLabelHeight = _tallestLabelOutside(
      labelPainters,
      total,
      fullOuterRadius,
    );
    final outerRadius = outsideLabelHeight == 0
        ? fullOuterRadius
        : fullOuterRadius - outsideLabelHeight - _outsideLabelGap;
    final midRadius = outerRadius - thickness / 2;

    var startAngle = -math.pi / 2;
    for (var sliceIndex = 0; sliceIndex < slices.length; sliceIndex++) {
      final slice = slices[sliceIndex];
      final sweep = (slice.value / total) * math.pi * 2;
      EChartGlaze.paintArc(
        canvas,
        center: center,
        midRadius: midRadius,
        thickness: thickness,
        startAngle: startAngle + gapRadians / 2,
        sweep: sweep - gapRadians,
        color: slice.color,
      );
      final labelPainter = labelPainters[sliceIndex];
      if (labelPainter != null && slice.value > 0) {
        _paintLabel(
          canvas,
          center: center,
          outerRadius: outerRadius,
          midAngle: startAngle + sweep / 2,
          sweep: sweep,
          slice: slice,
          labelPainter: labelPainter,
        );
      }
      startAngle += sweep;
    }
  }

  void _paintLabel(
    Canvas canvas, {
    required Offset center,
    required double outerRadius,
    required double midAngle,
    required double sweep,
    required EDonutSlice slice,
    required TextPainter labelPainter,
  }) {
    final direction = Offset(math.cos(midAngle), math.sin(midAngle));
    final midRadius = outerRadius - thickness / 2;
    if (_fitsInSlice(
      labelPainter,
      midAngle: midAngle,
      sweep: sweep,
      midRadius: midRadius,
    )) {
      labelPainter.text = _labelSpan(
        slice.label!,
        _contrastingText(slice.color),
      );
      labelPainter.layout();
      final labelCenter = center + direction * midRadius;
      labelPainter.paint(
        canvas,
        labelCenter - Offset(labelPainter.width / 2, labelPainter.height / 2),
      );
      return;
    }
    final anchor = center + direction * (outerRadius + _outsideLabelGap);
    // Grow the label away from the ring: leftward on the left half,
    // upward on the top half, centered where the ring is vertical.
    final labelLeft = anchor.dx - labelPainter.width * (1 - direction.dx) / 2;
    final labelTop = anchor.dy - labelPainter.height * (1 - direction.dy) / 2;
    labelPainter.paint(canvas, Offset(labelLeft, labelTop));
  }

  /// A label fits when its box, turned to the slice's middle angle, spans
  /// no more than the ring's thickness radially and no more than the arc
  /// (minus the gaps) around it.
  bool _fitsInSlice(
    TextPainter labelPainter, {
    required double midAngle,
    required double sweep,
    required double midRadius,
  }) {
    final radialCos = math.cos(midAngle).abs();
    final radialSin = math.sin(midAngle).abs();
    final radialExtent =
        labelPainter.width * radialCos + labelPainter.height * radialSin;
    final aroundExtent =
        labelPainter.width * radialSin + labelPainter.height * radialCos;
    return radialExtent <= thickness * 0.92 &&
        aroundExtent <= (sweep - gapRadians) * midRadius * 0.9;
  }

  double _tallestLabelOutside(
    List<TextPainter?> labelPainters,
    double total,
    double fullOuterRadius,
  ) {
    var tallest = 0.0;
    var startAngle = -math.pi / 2;
    for (var sliceIndex = 0; sliceIndex < slices.length; sliceIndex++) {
      final labelPainter = labelPainters[sliceIndex];
      final sweep = (slices[sliceIndex].value / total) * math.pi * 2;
      final midAngle = startAngle + sweep / 2;
      startAngle += sweep;
      if (labelPainter == null || slices[sliceIndex].value <= 0) continue;
      if (_fitsInSlice(
        labelPainter,
        midAngle: midAngle,
        sweep: sweep,
        midRadius: fullOuterRadius - thickness / 2,
      )) {
        continue;
      }
      tallest = math.max(tallest, labelPainter.height);
    }
    return tallest;
  }

  TextPainter? _labelPainter(EDonutSlice slice) {
    if (slice.label == null) return null;
    return TextPainter(
      text: _labelSpan(slice.label!, EColors.textPrimary),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
  }

  TextSpan _labelSpan(String label, Color textColor) => TextSpan(
    text: label,
    style: EText.body.small.copyWith(
      color: textColor,
      fontWeight: FontWeight.w600,
      height: 1.15,
    ),
  );

  Color _contrastingText(Color sliceColor) =>
      ThemeData.estimateBrightnessForColor(sliceColor) == Brightness.light
      ? Colors.black
      : Colors.white;

  @override
  bool shouldRepaint(covariant _EDonutPainter oldDelegate) {
    return !identical(slices, oldDelegate.slices) ||
        thickness != oldDelegate.thickness ||
        gapRadians != oldDelegate.gapRadians;
  }
}
