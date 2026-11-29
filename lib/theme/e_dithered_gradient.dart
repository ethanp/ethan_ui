import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// A [LinearGradient] or [RadialGradient] without banding.
///
/// Flutter quantizes a gradient to 8 bits per channel and does not dither, so
/// a slow, dark, or translucent gradient shows visible steps (wide diagonal
/// stripes on a dark screen backdrop). This widget renders the gradient once
/// per size into a pixel image, rounding each channel up or down at random in
/// proportion to its fractional part. Steps become noise of at most one level.
/// A fixed noise tile (`EGrain`) cannot do this: it is not tied to the
/// gradient's own values and shifts a surface's average color.
///
/// Fills its parent. The image is made off the main isolate at device-pixel
/// resolution. The first frame shows nothing until it is ready, so put a flat
/// color beneath. While a changed size re-renders (after a short pause, so a
/// window drag does not render every frame), the previous image is stretched
/// in its place. [child] paints above.
class const EDitheredGradient({
  super.key,
  required final Gradient gradient,
  final Widget? child,
}) extends StatefulWidget {
  @override
  State<EDitheredGradient> createState() => _EDitheredGradientState();
}

class _EDitheredGradientState() extends State<EDitheredGradient> {
  static const _pauseBeforeRerender = Duration(milliseconds: 150);

  ui.Image? _renderedImage;
  Size? _requestedPixelSize;
  Gradient? _requestedGradient;
  Timer? _rerenderAfterPause;

  @override
  void dispose() {
    _rerenderAfterPause?.cancel();
    _renderedImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double pixelRatio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        _renderIfStale(
          Size(
            (constraints.maxWidth * pixelRatio).roundToDouble(),
            (constraints.maxHeight * pixelRatio).roundToDouble(),
          ),
        );
        return CustomPaint(
          painter: _RenderedGradientPainter(_renderedImage),
          child: widget.child,
        );
      },
    );
  }

  void _renderIfStale(Size pixelSize) {
    if (pixelSize.isEmpty) return;
    if (pixelSize == _requestedPixelSize &&
        widget.gradient == _requestedGradient) {
      return;
    }
    final bool isFirstRender = _requestedPixelSize == null;
    _requestedPixelSize = pixelSize;
    _requestedGradient = widget.gradient;
    _rerenderAfterPause?.cancel();
    if (isFirstRender) {
      unawaited(_render(pixelSize, widget.gradient));
      return;
    }
    _rerenderAfterPause = Timer(
      _pauseBeforeRerender,
      () => unawaited(_render(pixelSize, widget.gradient)),
    );
  }

  Future<void> _render(Size pixelSize, Gradient gradient) async {
    final pixels = await compute(
      DitheredGradientJob.renderPixels,
      DitheredGradientJob.of(gradient, pixelSize),
    );
    if (!_isStillWanted(pixelSize, gradient)) return;
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      pixelSize.width.toInt(),
      pixelSize.height.toInt(),
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    final ui.Image image = await completer.future;
    if (!_isStillWanted(pixelSize, gradient)) {
      image.dispose();
      return;
    }
    final ui.Image? previousImage = _renderedImage;
    setState(() => _renderedImage = image);
    previousImage?.dispose();
  }

  bool _isStillWanted(Size pixelSize, Gradient gradient) =>
      mounted &&
      pixelSize == _requestedPixelSize &&
      gradient == _requestedGradient;
}

class const _RenderedGradientPainter(final ui.Image? image)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final ui.Image? gradientImage = image;
    if (gradientImage == null) return;
    paintImage(
      canvas: canvas,
      rect: Offset.zero & size,
      image: gradientImage,
      fit: BoxFit.fill,
      filterQuality: FilterQuality.none,
    );
  }

  @override
  bool shouldRepaint(_RenderedGradientPainter oldDelegate) =>
      image != oldDelegate.image;
}

/// Everything needed to compute a dithered gradient's pixels in another
/// isolate: plain numbers only. A linear gradient runs from ([startX],
/// [startY]) to ([endX], [endY]); a radial one grows from that start point
/// out to [radius] (and [endX]/[endY] are unused).
class const DitheredGradientJob({
  required final int width,
  required final int height,
  required final bool isRadial,
  required final List<int> colorValues,
  required final List<double> stops,
  required final double startX,
  required final double startY,
  required final double endX,
  required final double endY,
  required final double radius,
}) {
  factory of(Gradient gradient, Size pixelSize) {
    final List<Color> colors = gradient.colors;
    final List<double> stops =
        gradient.stops ??
        [
          for (var index = 0; index < colors.length; index++)
            index / math.max(colors.length - 1, 1),
        ];
    final Gradient shape = gradient;
    if (shape is LinearGradient) {
      final Offset begin = shape.begin
          .resolve(TextDirection.ltr)
          .alongSize(pixelSize);
      final Offset end = shape.end
          .resolve(TextDirection.ltr)
          .alongSize(pixelSize);
      return DitheredGradientJob(
        width: pixelSize.width.toInt(),
        height: pixelSize.height.toInt(),
        isRadial: false,
        colorValues: colors.mapL((color) => color.toARGB32()),
        stops: stops,
        startX: begin.dx,
        startY: begin.dy,
        endX: end.dx,
        endY: end.dy,
        radius: 0,
      );
    }
    if (shape is RadialGradient) {
      final Offset center = shape.center
          .resolve(TextDirection.ltr)
          .alongSize(pixelSize);
      return DitheredGradientJob(
        width: pixelSize.width.toInt(),
        height: pixelSize.height.toInt(),
        isRadial: true,
        colorValues: colors.mapL((color) => color.toARGB32()),
        stops: stops,
        startX: center.dx,
        startY: center.dy,
        endX: 0,
        endY: 0,
        radius: shape.radius * pixelSize.shortestSide,
      );
    }
    throw ArgumentError('Only linear and radial gradients: $gradient');
  }

  /// Premultiplied RGBA bytes, row by row. Each channel is the exact
  /// (floating-point) gradient value rounded down or up at random, with the
  /// chance of rounding up equal to its fractional part, so a flat stretch of
  /// a slow gradient averages to the true value instead of stepping.
  static Uint8List renderPixels(DitheredGradientJob job) {
    final pixels = Uint8List(job.width * job.height * 4);
    final random = math.Random(0x5EED);
    var byteIndex = 0;
    for (var row = 0; row < job.height; row++) {
      for (var column = 0; column < job.width; column++) {
        final channels = job._premultipliedChannelsAt(
          job._positionAlongGradient(column + 0.5, row + 0.5),
        );
        final int randomBits = random.nextInt(0x100000000);
        for (var channel = 0; channel < 4; channel++) {
          final double roundUpChance =
              ((randomBits >> (8 * channel)) & 0xFF) / 256;
          pixels[byteIndex++] = (channels[channel] + roundUpChance)
              .floor()
              .clamp(0, 255);
        }
      }
    }
    return pixels;
  }

  /// 0 at the gradient's start, 1 at its end, clamped.
  double _positionAlongGradient(double x, double y) {
    if (isRadial) {
      return math.sqrt(math.pow(x - startX, 2) + math.pow(y - startY, 2)) /
          radius;
    }
    final double directionX = endX - startX;
    final double directionY = endY - startY;
    final double lengthSquared =
        directionX * directionX + directionY * directionY;
    if (lengthSquared == 0) return 0;
    return (((x - startX) * directionX + (y - startY) * directionY) /
            lengthSquared)
        .clamp(0.0, 1.0);
  }

  /// Premultiplied red, green, blue, alpha on a 0-255 scale, unrounded.
  List<double> _premultipliedChannelsAt(double along) {
    var upperIndex = stops.indexWhere((stop) => stop >= along);
    if (upperIndex == -1) upperIndex = stops.length - 1;
    final int lowerIndex = math.max(upperIndex - 1, 0);
    final double span = stops[upperIndex] - stops[lowerIndex];
    final double blend = span <= 0 ? 1 : (along - stops[lowerIndex]) / span;
    double mix(int shift) {
      final double lower = ((colorValues[lowerIndex] >> shift) & 0xFF)
          .toDouble();
      final double upper = ((colorValues[upperIndex] >> shift) & 0xFF)
          .toDouble();
      return lower + (upper - lower) * blend.clamp(0.0, 1.0);
    }

    final double alpha = mix(24);
    final double alphaFraction = alpha / 255;
    return [
      mix(16) * alphaFraction,
      mix(8) * alphaFraction,
      mix(0) * alphaFraction,
      alpha,
    ];
  }
}
