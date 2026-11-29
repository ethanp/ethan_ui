import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:material_ui/material_ui.dart' show Colors;

import '../theme/e_colors.dart';

/// The lit, slightly translucent glaze every chart mark is painted in.
///
/// Bars shade like a cylinder lit from the upper left, with a specular
/// streak. Donut rings bevel from a shadowed inner edge to a lit outer edge,
/// with a soft glow of their own color beneath and a highlight along the
/// outer rim.
abstract final class EChartGlaze() {
  static const _glazeAlpha = 0.9;
  static const _barShadow = Color(0x55000000);

  /// Top-corner radius of a bar's capping segment.
  static const barCornerRadius = 4.0;

  /// Paints one bar segment. [capsBar] rounds the top corners of the
  /// segment that ends its bar.
  static void paintBarSegment(
    Canvas canvas,
    Rect rect,
    Color color, {
    required bool capsBar,
  }) {
    final cornerRadius = Radius.circular(
      capsBar ? math.min(barCornerRadius, rect.width / 2) : 0,
    );
    final segmentShape = RRect.fromRectAndCorners(
      rect,
      topLeft: cornerRadius,
      topRight: cornerRadius,
    );
    canvas.drawRRect(
      segmentShape,
      Paint()
        ..shader = LinearGradient(
          colors: [
            _glazed(_lit(color, 0.14)),
            _glazed(color),
            _glazed(_lit(color, -0.16)),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(rect),
    );
    _paintSpecularStreak(canvas, rect, segmentShape, color.a);
    // A shadowed seam on top of each stacked segment reads as separate
    // pieces of the same material instead of one bar of changing color.
    if (!capsBar) {
      canvas.drawLine(
        rect.topLeft,
        rect.topRight,
        Paint()
          ..color = _barShadow
          ..strokeWidth = 1,
      );
    }
  }

  static void _paintSpecularStreak(
    Canvas canvas,
    Rect rect,
    RRect segmentShape,
    double opacity,
  ) {
    if (rect.width < 4) return;
    final streak = Rect.fromLTWH(
      rect.left + rect.width * 0.16,
      rect.top,
      math.max(1.0, rect.width * 0.14),
      rect.height,
    );
    canvas.save();
    canvas.clipRRect(segmentShape);
    canvas.drawRect(
      streak,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.25 * opacity),
            Colors.white.withValues(alpha: 0.04 * opacity),
          ],
        ).createShader(streak),
    );
    canvas.restore();
  }

  /// Paints one donut slice as an arc of [thickness] centered on
  /// [midRadius].
  static void paintArc(
    Canvas canvas, {
    required Offset center,
    required double midRadius,
    required double thickness,
    required double startAngle,
    required double sweep,
    required Color color,
  }) {
    if (sweep <= 0) return;
    final arcBounds = Rect.fromCircle(center: center, radius: midRadius);
    Paint ringPaint(double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.butt;

    final innerRadius = midRadius - thickness / 2;
    final outerRadius = midRadius + thickness / 2;
    canvas.drawArc(
      arcBounds,
      startAngle,
      sweep,
      false,
      ringPaint(thickness * 0.9)
        ..color = color.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.drawArc(
      arcBounds,
      startAngle,
      sweep,
      false,
      ringPaint(thickness)
        ..shader = RadialGradient(
          colors: [
            _glazed(_lit(color, -0.18)),
            _glazed(color),
            _glazed(_lit(color, 0.12)),
          ],
          stops: [innerRadius / outerRadius, 0.82, 1],
        ).createShader(Rect.fromCircle(center: center, radius: outerRadius)),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: outerRadius - thickness * 0.16),
      startAngle,
      sweep,
      false,
      ringPaint(thickness * 0.1)
        ..color = EColors.bevelHighlight
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
  }

  /// Keeps a caller's dimming: glaze translucency multiplies existing alpha.
  static Color _glazed(Color color) =>
      color.withValues(alpha: color.a * _glazeAlpha);

  static Color _lit(Color color, double lightnessShift) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness + lightnessShift).clamp(0.0, 1.0))
        .toColor();
  }
}
