import 'package:material_ui/material_ui.dart';

import '../theme/e_layout.dart';

/// How far type grows or shrinks with the width it is laid out in.
/// [referenceWidth] is the width the type ramp was designed for, in phone
/// points; it is multiplied by [ELayout.typeScale] so the macOS ramp's own
/// 1.25 is the starting point there, never compounded by a wider window.
class const EWidthScaledTypeBounds({
  required final double referenceWidth,
  final double minScale = 1.0,
  final double maxScale = 1.4,
}) {
  double scaleForWidth(double width) {
    if (!width.isFinite) return minScale;
    return (width / (referenceWidth * ELayout.typeScale)).clamp(
      minScale,
      maxScale,
    );
  }
}

/// The type scale in effect where a widget builds. 1.0 outside any
/// [EWidthScaledType].
class const EWidthTypeScale(final double scale) {
  /// [style] with its font size multiplied by [scale]; everything else kept.
  TextStyle apply(TextStyle style) {
    if (scale == 1.0 || style.fontSize == null) return style;
    return style.copyWith(fontSize: style.fontSize! * scale);
  }

  /// A length that should grow with the type, such as a figure column width.
  double length(double designLength) => designLength * scale;
}

/// Type size follows available width: descendants read
/// [EWidthScaledType.of] and [EWidthTypeScale.apply] their styles, so text
/// grows to fill a wide card and stays at its designed size on a phone.
class const EWidthScaledType({
  super.key,
  required final EWidthScaledTypeBounds bounds,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => EWidthScaledType.forKnownWidth(
        bounds: bounds,
        width: constraints.maxWidth,
        child: child,
      ),
    );
  }

  /// For a parent that already knows the width it will give [child] (a tile
  /// grid), so no [LayoutBuilder] sits under intrinsic-height layout.
  static Widget forKnownWidth({
    required EWidthScaledTypeBounds bounds,
    required double width,
    required Widget child,
  }) {
    return _EWidthTypeScaleScope(
      typeScale: EWidthTypeScale(bounds.scaleForWidth(width)),
      child: child,
    );
  }

  static EWidthTypeScale of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_EWidthTypeScaleScope>()
          ?.typeScale ??
      const EWidthTypeScale(1.0);
}

class const _EWidthTypeScaleScope({
  required final EWidthTypeScale typeScale,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_EWidthTypeScaleScope oldWidget) =>
      oldWidget.typeScale.scale != typeScale.scale;
}
