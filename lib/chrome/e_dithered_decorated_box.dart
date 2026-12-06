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
            child: Padding(
              padding: borderInsets,
              child: ClipRRect(
                borderRadius: radius ?? BorderRadius.zero,
                child: EDitheredGradient(gradient: gradient),
              ),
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
