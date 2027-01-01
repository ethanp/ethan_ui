import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_dithered_gradient.dart';

/// The backdrop of every screen: the dark background lit by a cool teal glow
/// from the top and a warm ember glow from the lower right.
///
/// Redrawing the three gradient layers fills the whole window three times over,
/// which keeps the GPU busy on a large screen. So once the window's size holds
/// still they are drawn a single time into one opaque image, at full physical
/// resolution so the dithering survives, and later frames copy that image.
/// While the size is changing they are drawn live.
class const EScaffoldBackdrop({super.key}) extends StatefulWidget {
  /// How long a size must hold before an image is made for it.
  static const sizeSettleTime = Duration(milliseconds: 300);

  @override
  State<EScaffoldBackdrop> createState() => _EScaffoldBackdropState();
}

class _EScaffoldBackdropState() extends State<EScaffoldBackdrop> {
  @override
  void dispose() {
    _SharedBackdropImages.instance.release(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BackdropPainter(
        owner: this,
        shaderLoad: EDitheredGradient.shaderLoad,
        devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
      ),
      child: const SizedBox.expand(),
    );
  }
}

/// What makes two backdrops the same picture.
class const _BackdropSize(final Size logical, final double devicePixelRatio) {
  int get pixelWidth => (logical.width * devicePixelRatio).round();
  int get pixelHeight => (logical.height * devicePixelRatio).round();

  @override
  bool operator ==(Object other) =>
      other is _BackdropSize &&
      other.logical == logical &&
      other.devicePixelRatio == devicePixelRatio;

  @override
  int get hashCode => Object.hash(logical, devicePixelRatio);
}

/// The backdrop images, one per size on screen however many screens are
/// stacked or tabbed at it. An image is made once its size has been wanted for
/// [EScaffoldBackdrop.sizeSettleTime], and dropped when no backdrop wants that
/// size any more. Notifies when a new image is ready.
class _SharedBackdropImages._() extends ChangeNotifier {
  static final instance = _SharedBackdropImages._();

  final _wantedSizes = <Object, _BackdropSize>{};
  final _images = <_BackdropSize, ui.Image>{};
  final _settling = <_BackdropSize, Timer>{};

  /// Records that [owner] now paints at [size], and returns that size's image
  /// if it has been made.
  ui.Image? imageFor(Object owner, _BackdropSize size) {
    if (_wantedSizes[owner] != size) {
      _wantedSizes[owner] = size;
      _dropUnwanted();
    }
    final ui.Image? image = _images[size];
    if (image == null) {
      _settling[size] ??= Timer(
        EScaffoldBackdrop.sizeSettleTime,
        () => _makeImage(size),
      );
    }
    return image;
  }

  void release(Object owner) {
    _wantedSizes.remove(owner);
    _dropUnwanted();
  }

  void _dropUnwanted() {
    final Set<_BackdropSize> wanted = _wantedSizes.values.toSet();
    _settling.removeWhere((size, timer) {
      if (wanted.contains(size)) return false;
      timer.cancel();
      return true;
    });
    _images.removeWhere((size, image) {
      if (wanted.contains(size)) return false;
      image.dispose();
      return true;
    });
  }

  void _makeImage(_BackdropSize size) {
    _settling.remove(size);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(size.devicePixelRatio);
    _BackdropPainter.paintLayers(
      canvas,
      size.logical,
      devicePixelRatio: size.devicePixelRatio,
    );
    final ui.Picture picture = recorder.endRecording();
    _images[size] = picture.toImageSync(size.pixelWidth, size.pixelHeight);
    picture.dispose();
    notifyListeners();
  }
}

class _BackdropPainter({
  required final Object owner,
  required final ValueListenable<Object?> shaderLoad,
  required final double devicePixelRatio,
}) extends CustomPainter {
  this
    : super(
        repaint: Listenable.merge([_SharedBackdropImages.instance, shaderLoad]),
      );

  static const _topGlowHeight = 240.0;

  static void paintLayers(
    Canvas canvas,
    Size size, {
    required double devicePixelRatio,
  }) {
    canvas.drawRect(Offset.zero & size, Paint()..color = EColors.background);
    for (final Gradient gradient in const [
      EColors.scaffoldGradient,
      EColors.ambientEmberGlowGradient,
    ]) {
      EDitheredGradient.paintOn(
        canvas,
        size,
        gradient,
        devicePixelRatio: devicePixelRatio,
      );
    }
    EDitheredGradient.paintOn(
      canvas,
      Size(size.width, math.min(_topGlowHeight, size.height)),
      EColors.ambientGlowGradient,
      devicePixelRatio: devicePixelRatio,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final backdropSize = _BackdropSize(size, devicePixelRatio);
    // An image made before the shader loaded would keep its banding.
    final ui.Image? image = shaderLoad.value == null
        ? null
        : _SharedBackdropImages.instance.imageFor(owner, backdropSize);
    if (image == null) {
      paintLayers(canvas, size, devicePixelRatio: devicePixelRatio);
      return;
    }
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      Offset.zero &
          Size(image.width / devicePixelRatio, image.height / devicePixelRatio),
      Paint()..filterQuality = FilterQuality.none,
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter oldDelegate) =>
      devicePixelRatio != oldDelegate.devicePixelRatio ||
      owner != oldDelegate.owner;
}
