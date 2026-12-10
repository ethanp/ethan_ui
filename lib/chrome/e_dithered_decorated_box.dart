import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/e_dithered_gradient.dart';

/// A [Container] whose [decoration]'s gradient is dithered, for decorations
/// built as a [BoxDecoration] that a host app shares across screens.
///
/// `BoxDecoration.gradient` bands on dark or translucent gradients, so the
/// gradient is taken off the decoration and painted by [EDitheredGradient]
/// inside the border, clipped to the decoration's corner radius. Everything
/// else on the decoration (border, shadow, flat color) paints as usual. A
/// decoration without a gradient behaves like a plain [Container].
///
/// [Container] already insets its child by the border width, so the fill sits
/// flush against the border's inner edge. Its corners follow that edge (the
/// outer radius minus the border width), so no sliver of the flat color shows
/// between the fill and a rounded border.
///
/// Only a uniform [BorderRadius] and a [BoxShape.rectangle] decoration are
/// supported. A flat color beneath fills the frame before the dithered image
/// is ready.
class const EDitheredDecoratedBox({
  super.key,
  required final BoxDecoration decoration,
  required final Widget child,
  final EdgeInsetsGeometry? padding,
  final double? width,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final Gradient? gradient = decoration.gradient;
    if (gradient == null) {
      return Container(
        width: width,
        padding: padding,
        decoration: decoration,
        child: child,
      );
    }
    final BorderRadius? radius = decoration.borderRadius?.resolve(
      Directionality.of(context),
    );
    final EdgeInsets borderInsets =
        decoration.border?.dimensions.resolve(Directionality.of(context)) ??
        EdgeInsets.zero;
    return Container(
      width: width,
      decoration: BoxDecoration(
        color:
            decoration.color ??
            Color.lerp(gradient.colors.first, gradient.colors.last, 0.5),
        borderRadius: decoration.borderRadius,
        border: decoration.border,
        boxShadow: decoration.boxShadow,
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius:
                  radius?.deflatedBy(borderInsets) ?? BorderRadius.zero,
              child: EDitheredGradient(gradient: gradient),
            ),
          ),
          if (padding == null)
            child
          else
            Padding(padding: padding!, child: child),
        ],
      ),
    );
  }
}

extension on BorderRadius {
  /// The radius of the inner edge of a border of width [borderInsets] drawn
  /// along this radius.
  BorderRadius deflatedBy(EdgeInsets borderInsets) {
    Radius corner(Radius outer, double insetAcross, double insetDown) =>
        Radius.elliptical(
          math.max(0, outer.x - insetAcross),
          math.max(0, outer.y - insetDown),
        );
    return BorderRadius.only(
      topLeft: corner(topLeft, borderInsets.left, borderInsets.top),
      topRight: corner(topRight, borderInsets.right, borderInsets.top),
      bottomLeft: corner(bottomLeft, borderInsets.left, borderInsets.bottom),
      bottomRight: corner(bottomRight, borderInsets.right, borderInsets.bottom),
    );
  }
}
