import 'dart:math' as math;

import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/e_chart_axis.dart';
import 'e_chart_value_scale.dart';

/// Which side of the plot the captions sit on; they hug the plot's edge.
enum EChartYLabelsSide() {
  left,
  right,
}

/// Value ticks that stay put while the plot scrolls. Place one on each
/// [side] of the plot, so recent values can be read off the right.
class const EChartYLabels({
  required final EChartValueScale scale,
  required final double height,
  final double topPadding = 0,
  final double bottomPadding = 0,
  final double width = 36,
  final EChartYLabelsSide side = EChartYLabelsSide.left,
  final String Function(double value)? formatTick,
}) extends StatelessWidget {
  static const _gapBesidePlot = 4.0;

  static double gutterWidthFor({
    required EChartValueScale scale,
    String Function(double value)? formatTick,
    double minWidth = 36,
  }) {
    final captions = scale.ticks.mapL(
      (tick) => formatTick?.call(tick) ?? scale.caption(tick),
    );
    return math.max(
      minWidth,
      captions.widestLaidOutWidth(EChartAxis.tickLabel) + _gapBesidePlot,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: gutterWidthFor(
        scale: scale,
        formatTick: formatTick,
        minWidth: width,
      ),
      height: height,
      child: CustomPaint(
        painter: _EChartYLabelsPainter(
          scale: scale,
          topPadding: topPadding,
          bottomPadding: bottomPadding,
          side: side,
          formatTick: formatTick,
        ),
      ),
    );
  }
}

class const _EChartYLabelsPainter({
  required final EChartValueScale scale,
  required final double topPadding,
  required final double bottomPadding,
  required final EChartYLabelsSide side,
  required final String Function(double value)? formatTick,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final plotHeight = size.height - topPadding - bottomPadding;
    if (plotHeight <= 0) return;
    for (final tick in scale.ticks) {
      final textPainter = TextPainter(
        text: TextSpan(
          text: formatTick?.call(tick) ?? scale.caption(tick),
          style: EChartAxis.tickLabel,
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final tickY =
          topPadding +
          (1 - scale.fractionFromBottom(tick)) * plotHeight -
          textPainter.height / 2;
      final captionX = switch (side) {
        EChartYLabelsSide.left =>
          size.width - textPainter.width - EChartYLabels._gapBesidePlot,
        EChartYLabelsSide.right => EChartYLabels._gapBesidePlot,
      };
      textPainter.paint(canvas, Offset(captionX, tickY));
    }
  }

  @override
  bool shouldRepaint(covariant _EChartYLabelsPainter oldDelegate) {
    return oldDelegate.scale != scale ||
        oldDelegate.topPadding != topPadding ||
        oldDelegate.bottomPadding != bottomPadding ||
        oldDelegate.side != side ||
        oldDelegate.formatTick != formatTick;
  }
}
