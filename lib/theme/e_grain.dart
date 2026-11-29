import 'package:material_ui/material_ui.dart';

/// Prefer `EDitheredGradient` for new work: it dithers the gradient's own
/// values and leaves no visible texture, where this tile reads as grain on
/// glass surfaces. Kept for the sheet panels and themes that still use it.
///
/// Faint noise laid over a gradient so its 8-bit color steps stop reading as
/// contour bands (the "plaid" on dark, low-contrast backgrounds). Flutter
/// does not dither gradients itself.
///
/// Put [image] on any [BoxDecoration] that has a gradient:
/// `BoxDecoration(gradient: ..., image: EGrain.image)`. It paints above the
/// gradient and inside the decoration's border radius. For a gradient drawn by
/// a stack of layers, add one `DecoratedBox` carrying only [image] above the
/// top layer (see EScaffoldShell).
abstract final class EGrain() {
  /// The tile's values stay in the dark range (0–70 of 255) so this adds about
  /// a level of noise without lightening the surface it sits on.
  static const DecorationImage image = DecorationImage(
    image: AssetImage('assets/grain/noise_tile.png', package: 'ethan_ui'),
    repeat: ImageRepeat.repeat,
    opacity: 0.06,
    scale: 2,
    filterQuality: FilterQuality.none,
  );
}
