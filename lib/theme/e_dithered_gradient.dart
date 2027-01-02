import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// A [LinearGradient] or [RadialGradient] without banding.
///
/// Flutter quantizes a gradient to 8 bits per channel and does not dither, so
/// a slow, dark, or translucent gradient shows visible steps (wide diagonal
/// stripes on a dark screen backdrop). This widget paints the gradient with a
/// fragment shader that rounds each channel up or down at random in
/// proportion to its fractional part, so steps become noise of at most one
/// level. A fixed noise tile cannot do this: it is not tied to the gradient's
/// own values and shifts a surface's average color.
///
/// Fills its parent. The shader runs on the GPU at paint time at any size, so
/// there is nothing to wait for. For the first few frames of an app's life,
/// while the shader program loads, the plain (banded) gradient is painted in
/// its place. Dithers up to [DitheredGradientUniforms.maxColors] colors with
/// clamped tiling; a gradient with more colors is painted plain, banding and
/// all, since the shader cannot hold them. [child] paints above.
class const EDitheredGradient({
  super.key,
  required final Gradient gradient,
  final Widget? child,
}) extends StatelessWidget {
  /// Loads the shader program now, so a widget test paints the dithered
  /// gradient from its first frame.
  static Future<void> loadShaderForWidgetTests() =>
      _DitheredGradientProgram.loadNow();

  /// Makes widgets paint plain gradients until [loadShaderForWidgetTests] is
  /// called: drops a shader program that is loaded or on its way, since test
  /// files run as one bundle share it, and keeps widgets from loading it in
  /// the background.
  static void stayPlainForWidgetTests() =>
      _DitheredGradientProgram.unloadAndStayPlain();

  /// Whether [paintOn] dithers yet. Starts the shader's load, and notifies
  /// once it is done.
  static ValueListenable<Object?> get shaderLoad {
    _DitheredGradientProgram.startLoadingOnce();
    return _DitheredGradientProgram.loaded;
  }

  /// Fills [size] from the canvas's origin with [gradient]: dithered, or plain
  /// (banded) while [shaderLoad] is still null.
  static void paintOn(
    Canvas canvas,
    Size size,
    Gradient gradient, {
    required double devicePixelRatio,
  }) => _DitheredGradientPainter(
    gradient: gradient,
    devicePixelRatio: devicePixelRatio,
  ).paint(canvas, size);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DitheredGradientPainter(
        gradient: gradient,
        devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
      ),
      child: child,
    );
  }
}

/// Loads the shader program once for the whole app.
abstract final class _DitheredGradientProgram() {
  /// Where a package's asset lives for an app that depends on it, then where
  /// it lives when ethan_ui is itself the root package (its own tests).
  static const _assetKeys = [
    'packages/ethan_ui/shaders/dithered_gradient.frag',
    'shaders/dithered_gradient.frag',
  ];

  static final ValueNotifier<ui.FragmentProgram?> loaded =
      ValueNotifier<ui.FragmentProgram?>(null);
  static bool _isLoading = false;
  static bool _isBackgroundLoadSkipped = false;

  static void startLoadingOnce() {
    if (loaded.value != null || _isLoading || _isBackgroundLoadSkipped) return;
    _isLoading = true;
    unawaited(_loadInBackground());
  }

  static void unloadAndStayPlain() {
    _isBackgroundLoadSkipped = true;
    loaded.value = null;
  }

  static Future<void> loadNow() async {
    if (loaded.value != null) return;
    _isLoading = true;
    loaded.value = await _load();
  }

  static Future<void> _loadInBackground() async {
    final ui.FragmentProgram? program = await _load();
    // Skipping may have been asked for while this load was under way.
    if (_isBackgroundLoadSkipped) return;
    loaded.value = program;
  }

  /// Null when the shader cannot be loaded, which is reported outside tests.
  static Future<ui.FragmentProgram?> _load() async {
    Object? lastError;
    StackTrace? lastStackTrace;
    for (final String assetKey in _assetKeys) {
      try {
        return await ui.FragmentProgram.fromAsset(assetKey);
      } catch (error, stackTrace) {
        lastError = error;
        lastStackTrace = stackTrace;
      }
    }
    _isLoading = false;
    // `flutter test` runs on the host's Skia backend, for which the shader is
    // not compiled; widgets there keep painting the plain gradient.
    if (Platform.environment.containsKey('FLUTTER_TEST')) return null;
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: lastError!,
        stack: lastStackTrace,
        library: 'ethan_ui',
        context: ErrorDescription('loading the dithered gradient shader'),
      ),
    );
    return null;
  }
}

class _DitheredGradientPainter({
  required final Gradient gradient,
  required final double devicePixelRatio,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final ui.FragmentProgram? program = _DitheredGradientProgram.loaded.value;
    final bool exceedsShaderColors =
        gradient.colors.length > DitheredGradientUniforms.maxColors;
    if (program == null || exceedsShaderColors) {
      _DitheredGradientProgram.startLoadingOnce();
      canvas.drawRect(
        Offset.zero & size,
        Paint()..shader = gradient.createShader(Offset.zero & size),
      );
      return;
    }
    final ui.FragmentShader shader = program.fragmentShader();
    DitheredGradientUniforms.of(
      gradient,
      size,
      devicePixelRatio: devicePixelRatio,
    ).writeTo(shader);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    shader.dispose();
  }

  @override
  bool shouldRepaint(_DitheredGradientPainter oldDelegate) =>
      gradient != oldDelegate.gradient ||
      devicePixelRatio != oldDelegate.devicePixelRatio;
}

/// Everything the dithered gradient shader reads, as plain numbers.
///
/// A linear gradient runs from ([startX], [startY]) to ([endX], [endY]); a
/// radial one grows from that start point out to [radius]. Positions are in
/// the painted rect's own pixels. [colors] and [stops] always have
/// [maxColors] entries, the last color and a stop of 1 filling unused slots.
class const DitheredGradientUniforms({
  required final bool isRadial,
  required final double startX,
  required final double startY,
  required final double endX,
  required final double endY,
  required final double radius,
  required final List<Color> colors,
  required final List<double> stops,
  required final double devicePixelRatio,
}) {
  static const maxColors = 8;

  /// [devicePixelRatio] only sets how fine the dither noise is.
  factory of(Gradient gradient, Size size, {double devicePixelRatio = 1}) {
    final List<Color> sourceColors = gradient.colors;
    if (sourceColors.length > maxColors) {
      throw ArgumentError('At most $maxColors gradient colors: $gradient');
    }
    final List<double> sourceStops =
        gradient.stops ??
        [
          for (var index = 0; index < sourceColors.length; index++)
            index / math.max(sourceColors.length - 1, 1),
        ];
    final List<Color> colors = [
      ...sourceColors,
      for (var index = sourceColors.length; index < maxColors; index++)
        sourceColors.last,
    ];
    final List<double> stops = [
      ...sourceStops,
      for (var index = sourceStops.length; index < maxColors; index++) 1.0,
    ];
    final Gradient shape = gradient;
    if (shape is LinearGradient) {
      final Offset begin = shape.begin
          .resolve(TextDirection.ltr)
          .alongSize(size);
      final Offset end = shape.end.resolve(TextDirection.ltr).alongSize(size);
      return DitheredGradientUniforms(
        isRadial: false,
        startX: begin.dx,
        startY: begin.dy,
        endX: end.dx,
        endY: end.dy,
        radius: 0,
        colors: colors,
        stops: stops,
        devicePixelRatio: devicePixelRatio,
      );
    }
    if (shape is RadialGradient) {
      final Offset center = shape.center
          .resolve(TextDirection.ltr)
          .alongSize(size);
      return DitheredGradientUniforms(
        isRadial: true,
        startX: center.dx,
        startY: center.dy,
        endX: 0,
        endY: 0,
        radius: shape.radius * size.shortestSide,
        colors: colors,
        stops: stops,
        devicePixelRatio: devicePixelRatio,
      );
    }
    throw ArgumentError('Only linear and radial gradients: $gradient');
  }

  /// Writes the floats in the order the shader declares its uniforms.
  void writeTo(ui.FragmentShader shader) {
    final List<double> floats = asFloats;
    for (var index = 0; index < floats.length; index++) {
      shader.setFloat(index, floats[index]);
    }
  }

  List<double> get asFloats => [
    devicePixelRatio,
    startX,
    startY,
    endX,
    endY,
    radius,
    isRadial ? 1.0 : 0.0,
    for (final Color color in colors) ...[color.r, color.g, color.b, color.a],
    ...stops,
  ];
}
