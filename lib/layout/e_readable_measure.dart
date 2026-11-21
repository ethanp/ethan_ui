import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/e_layout.dart';

/// Holds prose (or a label → value table) to a comfortable line length and
/// sits it at the left, so a wide window does not stretch one line of text,
/// or a label and its value, across the whole screen. Given loose width (a
/// [Wrap]), it is only as wide as its child, so measures can sit side by side.
///
/// Its intrinsic height is the child's at the capped width, so it measures
/// right inside equal-height rows ([EBalancedRowsTileGrid], [IntrinsicHeight]).
class const EReadableMeasure({
  super.key,
  required final Widget child,
  final double maxWidth = ELayout.feedContentMaxWidth,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      widthFactor: 1,
      child: _MaxWidthBox(maxWidth: maxWidth, child: child),
    );
  }
}

/// A [ConstrainedBox] to [maxWidth] that also caps the width it asks its
/// child's intrinsic height at; [ConstrainedBox] passes the full width
/// through, which undercounts wrapped lines.
class const _MaxWidthBox({required final double maxWidth, required super.child})
    extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMaxWidthBox(
    additionalConstraints: BoxConstraints(maxWidth: maxWidth),
  );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMaxWidthBox renderObject,
  ) {
    renderObject.additionalConstraints = BoxConstraints(maxWidth: maxWidth);
  }
}

class _RenderMaxWidthBox({required super.additionalConstraints})
    extends RenderConstrainedBox {
  @override
  double computeMinIntrinsicHeight(double width) =>
      super.computeMinIntrinsicHeight(
        math.min(width, additionalConstraints.maxWidth),
      );

  @override
  double computeMaxIntrinsicHeight(double width) =>
      super.computeMaxIntrinsicHeight(
        math.min(width, additionalConstraints.maxWidth),
      );
}
