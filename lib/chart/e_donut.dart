import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_layout.dart';
import '../theme/e_text.dart';
import 'e_chart_glaze.dart';
import 'e_donut_layout.dart';

/// One share of a whole. [label] (may span lines) is drawn on or beside the
/// slice, in [labelColor] when given (a host can tint it to say whether the
/// share is where it should be).
class const EDonutSlice({
  required final double value,
  required final Color color,
  final String? label,
  final Color? labelColor,
});

/// Share-of-whole ring, glazed ([EChartGlaze]).
///
/// Labels never overlap: one sits on its slice when it fits there,
/// otherwise just outside by its slice with a leader line, at least
/// [minLabelGap] from its neighbors ([EDonutLayout]). Each label is on a
/// soft dark halo, so it stays legible where it overhangs the ring. [minHoleRadius] keeps
/// the middle clear for content the host stacks there, such as a total.
class const EDonut({
  required final List<EDonutSlice> slices,
  final double thickness = 22,
  final double gapRadians = 0.04,
  final double minLabelGap = 10,
  final double minHoleRadius = 0,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _EDonutPainter(
        slices: slices,
        thickness: thickness,
        gapRadians: gapRadians,
        minLabelGap: minLabelGap,
        minHoleRadius: minHoleRadius,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _EDonutPainter({
  required final List<EDonutSlice> slices,
  required final double thickness,
  required final double gapRadians,
  required final double minLabelGap,
  required final double minHoleRadius,
}) extends CustomPainter {
  /// Room around the text that the halo fades through; counted in the
  /// label's size so the 10px gaps hold between halos, not just text.
  static const _haloPadding = EdgeInsets.symmetric(horizontal: 6, vertical: 3);
  static const _haloColor = Color(0x73101318);
  static const _haloBlurSigma = 7.0;

  @override
  void paint(Canvas canvas, Size size) {
    final List<TextPainter?> labelPainters = slices.mapL(
      (slice) => slice.label == null
          ? null
          : _laidOutLabel(
              slice.label!,
              slice.labelColor ?? EColors.textPrimary,
            ),
    );
    final layout = EDonutLayout(
      size: size,
      values: slices.mapL((slice) => slice.value),
      labelSizes: labelPainters.mapL(
        (labelPainter) => labelPainter == null
            ? null
            : _haloPadding.inflateSize(labelPainter.size),
      ),
      thickness: thickness,
      gapRadians: gapRadians,
      minLabelGap: minLabelGap,
      minHoleRadius: minHoleRadius,
    );
    if (layout.total <= 0) return;

    for (var sliceIndex = 0; sliceIndex < slices.length; sliceIndex++) {
      EChartGlaze.paintArc(
        canvas,
        center: layout.center,
        midRadius: layout.midRadius,
        thickness: layout.ringThickness,
        startAngle: layout.startAngles[sliceIndex] + gapRadians / 2,
        sweep: layout.sweeps[sliceIndex] - gapRadians,
        color: slices[sliceIndex].color,
      );
    }
    for (var sliceIndex = 0; sliceIndex < slices.length; sliceIndex++) {
      final EDonutLabelPlacement? placement =
          layout.labelPlacements[sliceIndex];
      if (placement == null) continue;
      _paintLabelOnHalo(
        canvas,
        slices[sliceIndex],
        placement,
        labelPainters[sliceIndex]!,
      );
    }
  }

  void _paintLabelOnHalo(
    Canvas canvas,
    EDonutSlice slice,
    EDonutLabelPlacement placement,
    TextPainter labelPainter,
  ) {
    if (!placement.isInsideRing) {
      canvas.drawLine(
        placement.leaderFromSlice!,
        placement.leaderToLabel!,
        Paint()
          ..color = slice.color.withValues(alpha: 0.8)
          ..strokeWidth = 1.2
          ..strokeCap = StrokeCap.round,
      );
    }
    // A blurred dark wash, no edge: enough to lift the text off a busy ring
    // without drawing a box around it.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        placement.rect.deflate(2),
        const Radius.circular(ELayout.radiusSm),
      ),
      Paint()
        ..color = _haloColor
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, _haloBlurSigma),
    );
    labelPainter.paint(
      canvas,
      placement.rect.topLeft + Offset(_haloPadding.left, _haloPadding.top),
    );
  }

  TextPainter _laidOutLabel(String label, Color textColor) => TextPainter(
    text: TextSpan(
      text: label,
      style: EText.body.small.inChartFont.copyWith(
        color: textColor,
        fontWeight: FontWeight.w600,
        height: 1.15,
      ),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  bool shouldRepaint(covariant _EDonutPainter oldDelegate) {
    return !identical(slices, oldDelegate.slices) ||
        thickness != oldDelegate.thickness ||
        gapRadians != oldDelegate.gapRadians ||
        minLabelGap != oldDelegate.minLabelGap ||
        minHoleRadius != oldDelegate.minHoleRadius;
  }
}
