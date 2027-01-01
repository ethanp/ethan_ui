import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_dithered_gradient.dart';
import '../theme/e_layout.dart';
import '../widgets/e_selection_area.dart';

/// Semantic surface roles for the machined-console look.
enum ESurfaceKind() {
  /// Grouped content (cards, charts, side panels): a thin outline with no
  /// fill, so it sits on whatever is behind it. Something floating over other
  /// content needs an opaque kind.
  panel,

  /// List / project row.
  row,

  /// Recessed well (logs, PIN display).
  inset,

  /// Accent-tinted action plate (platform deploy targets).
  tinted,
}

/// Shared surface: outlined panels, brushed-metal rows and plates. Domain UI should use this instead of
/// hand-rolled gradients, borders, and shadows.
///
/// [ESurfaceKind.row] and [ESurfaceKind.tinted] stay flat (border + gradient
/// only) so dense interactive lists stay cheap to repaint.
class const ESurface({
  super.key,
  required final ESurfaceKind kind,
  required final Widget child,
  final EdgeInsetsGeometry? padding,
  final EdgeInsetsGeometry? margin,
  final Color? accent,
  final bool attention = false,
  final VoidCallback? onActivated,

  /// Runs on a double tap. While set, a single tap's [onActivated] waits out
  /// the double-tap window (about 300 ms) to be sure it is not the first half
  /// of a double tap. Ignored when [onActivated] is null.
  final VoidCallback? onDoubleActivated,
  final BorderRadius? borderRadius,

  /// Whether a non-tappable [ESurfaceKind.panel] lets its text be selected and
  /// copied. Pass false when [child] already provides its own selection
  /// (a log view) or is a chart/canvas.
  final bool selectable = true,
}) extends StatelessWidget {
  static const borderWidth = 1.0;

  /// Corner radius of [ESurfaceKind.panel] and of `EPanel`'s titled frame.
  static const outlineRadius = 8.0;

  @override
  Widget build(BuildContext context) {
    final Widget surface = _decoratedSurface();
    if (margin == null) return surface;
    return Padding(padding: margin!, child: surface);
  }

  Widget _decoratedSurface() {
    final radius =
        borderRadius ??
        ELayout.borderRadius(switch (kind) {
          ESurfaceKind.panel => outlineRadius,
          ESurfaceKind.row => ELayout.radiusXl,
          ESurfaceKind.inset => ELayout.radiusMd,
          ESurfaceKind.tinted => ELayout.radiusSm,
        });

    final Widget selectableChild =
        kind == ESurfaceKind.panel && onActivated == null && selectable
        ? ESelectionArea(child: child)
        : child;
    final content = padding == null
        ? selectableChild
        : Padding(padding: padding!, child: selectableChild);
    final decoration = _surfaceDecoration(radius);
    final Widget layeredContent = _withDitheredGradients(radius, content);

    if (onActivated == null) {
      return DecoratedBox(decoration: decoration, child: layeredContent);
    }

    final ShapeBorder roundedShape = RoundedRectangleBorder(
      borderRadius: radius,
    );
    return Material(
      color: Colors.transparent,
      shape: roundedShape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onActivated,
        onDoubleTap: onDoubleActivated,
        customBorder: roundedShape,
        splashColor: (accent ?? EColors.accentGlow).withValues(alpha: 0.16),
        highlightColor: (accent ?? EColors.accentGlow).withValues(alpha: 0.07),
        child: Ink(decoration: decoration, child: layeredContent),
      ),
    );
  }

  Gradient? get _fillGradient => switch (kind) {
    ESurfaceKind.panel => null,
    ESurfaceKind.row => EColors.metalRowGradient,
    ESurfaceKind.inset => null,
    ESurfaceKind.tinted => EColors.tintedMetalGradient(
      accent ?? EColors.accent,
    ),
  };

  /// Flutter's own `BoxDecoration.gradient` bands on dark, slow gradients, so
  /// the fill is painted by [EDitheredGradient] inside the border instead. The
  /// decoration keeps a flat color beneath for the frame before the dithered
  /// image is ready.
  Widget _withDitheredGradients(BorderRadius radius, Widget content) {
    final Gradient? fillGradient = _fillGradient;
    if (fillGradient == null) return content;
    return Stack(
      children: [
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.all(borderWidth),
            child: ClipRRect(
              borderRadius: radius - BorderRadius.circular(borderWidth),
              child: EDitheredGradient(gradient: fillGradient),
            ),
          ),
        ),
        content,
      ],
    );
  }

  Color? get _flatColorUntilDitheredGradientReady {
    if (kind == ESurfaceKind.inset) return EColors.surfaceInset;
    if (kind == ESurfaceKind.panel) return null;
    final List<Color> colors = _fillGradient!.colors;
    return Color.lerp(colors.first, colors.last, 0.5);
  }

  BoxDecoration _surfaceDecoration(BorderRadius radius) {
    final borderColor = attention
        ? EColors.warning.withValues(alpha: 0.4)
        : switch (kind) {
            ESurfaceKind.tinted => (accent ?? EColors.accentGlow).withValues(
              alpha: 0.38,
            ),
            ESurfaceKind.inset || ESurfaceKind.panel => EColors.border,
            ESurfaceKind.row => EColors.border.withValues(alpha: 0.95),
          };

    return BoxDecoration(
      color: _flatColorUntilDitheredGradientReady,
      borderRadius: radius,
      border: Border.all(color: borderColor, width: borderWidth),
    );
  }
}

enum EFrostEdge() {
  top,
  bottom,
  none,
}

/// Opaque frost fill for app bars and bottom bars.
///
/// Uses an opaque frost color — not [BackdropFilter] — so scrolling lists
/// underneath stay cheap to composite.
class const EFrostedFill({
  super.key,
  final Widget? child,
  final EFrostEdge edge = EFrostEdge.top,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final border = switch (edge) {
      EFrostEdge.top => const Border(
        bottom: BorderSide(color: EColors.frostBorder),
      ),
      EFrostEdge.bottom => const Border(
        top: BorderSide(color: EColors.frostBorder),
      ),
      EFrostEdge.none => null,
    };

    return DecoratedBox(
      decoration: BoxDecoration(color: EColors.frostFill, border: border),
      child: child ?? const SizedBox.expand(),
    );
  }
}
