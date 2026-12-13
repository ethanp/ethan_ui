import 'dart:typed_data';

import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_layout.dart';
import '../theme/e_text.dart';

enum EBeforeAfterCompareMode({required final IconData icon}) {
  fade(icon: Icons.opacity),
  divider(icon: Icons.vertical_split),
  sideBySide(icon: Icons.view_column_outlined);

  String get label => nameAsCapitalizedWords;

  EBeforeAfterCompareMode get next => values[(index + 1) % values.length];
}

/// Compares two PNG/JPEG images by fading [afterBytes] in over
/// [beforeBytes], by dragging a divider that has [beforeBytes] on its left
/// and [afterBytes] on its right, or by showing the old and new images side
/// by side (no slider).
///
/// The slider reads Old to New in both slider modes: its value is how much
/// of the new image shows. In divider mode that is the divider's own position,
/// so the divider moves the same way as the slider knob.
///
/// Each slider mode remembers its own value while the widget lives. Fade
/// amount 0 shows only the before image; divider position 0 shows only the
/// before image too (the after image fills the left of the divider). The mode toggle is replaced by a static icon when [canSwitchMode] is false.
/// Callbacks ending in `Changed` fire continuously while dragging; `ChangeEnd`
/// callbacks fire once on release.
class const EBeforeAfterImageCompare({
  required final Uint8List beforeBytes,
  required final Uint8List afterBytes,
  final EBeforeAfterCompareMode mode = EBeforeAfterCompareMode.fade,
  final bool canSwitchMode = true,
  final double initialFadeAmount = 0.0,
  final double initialDividerPosition = 0.5,
  final ValueChanged<EBeforeAfterCompareMode>? onModeChanged,
  final ValueChanged<double>? onFadeChanged,
  final ValueChanged<double>? onFadeChangeEnd,
  final ValueChanged<double>? onDividerChanged,
  final ValueChanged<double>? onDividerChangeEnd,
  final Matrix4? afterImageTransform,
  final Widget Function(Widget imageStack)? imageStageBuilder,
  final Widget? stageOverlay,
  final List<Widget> controlsBeforeSlider = const [],
  final List<Widget> controlsAfterSlider = const [],
  final double bottomPadding = 0,
}) extends StatefulWidget {
  @override
  State<EBeforeAfterImageCompare> createState() =>
      _EBeforeAfterImageCompareState();
}

class _EBeforeAfterImageCompareState() extends State<EBeforeAfterImageCompare> {
  late double _fadeAmount;
  late double _dividerPosition;
  late EBeforeAfterCompareMode _mode;

  @override
  void initState() {
    super.initState();
    _fadeAmount = widget.initialFadeAmount;
    _dividerPosition = widget.initialDividerPosition;
    _mode = widget.mode;
  }

  @override
  void didUpdateWidget(EBeforeAfterImageCompare oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode && _mode == oldWidget.mode) {
      _mode = widget.mode;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(child: _stage()),
        Padding(
          padding: EdgeInsets.only(bottom: widget.bottomPadding),
          child: _controls(),
        ),
      ],
    );
  }

  Widget _stage() {
    final imageStack = switch (_mode) {
      EBeforeAfterCompareMode.fade => _fadedImages(),
      EBeforeAfterCompareMode.divider => _dividedImages(),
      EBeforeAfterCompareMode.sideBySide => _imagesSideBySide(),
    };
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.imageStageBuilder?.call(imageStack) ??
            FittedBox(child: imageStack),
        ?widget.stageOverlay,
      ],
    );
  }

  Widget _afterImage() {
    final afterImage = Image.memory(
      widget.afterBytes,
      filterQuality: FilterQuality.high,
    );
    final afterImageTransform = widget.afterImageTransform;
    if (afterImageTransform == null) return afterImage;
    return Transform(
      key: const ValueKey<String>('before-after-after-image-transform'),
      transform: afterImageTransform,
      alignment: Alignment.topLeft,
      child: afterImage,
    );
  }

  Widget _fadedImages() {
    return Stack(
      children: [
        Image.memory(widget.beforeBytes, filterQuality: FilterQuality.high),
        Opacity(opacity: _fadeAmount, child: _afterImage()),
      ],
    );
  }

  Widget _imagesSideBySide() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Image.memory(widget.beforeBytes, filterQuality: FilterQuality.high),
        const SizedBox(width: ELayout.spaceMd),
        _afterImage(),
      ],
    );
  }

  Widget _dividedImages() {
    return Stack(
      children: [
        Image.memory(widget.beforeBytes, filterQuality: FilterQuality.high),
        ClipRect(
          clipper: _ClipLeftOfDivider(_dividerPosition),
          child: _afterImage(),
        ),
        _dividerDragStrip(),
      ],
    );
  }

  Widget _dividerDragStrip() {
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stackWidth = constraints.maxWidth;
          if (!stackWidth.isFinite || stackWidth <= 0) {
            return const SizedBox.shrink();
          }
          const handleHitFraction = 0.08;
          final handleWidth = stackWidth * handleHitFraction;
          final dividerX = stackWidth * _dividerPosition;
          return Stack(
            children: [
              Positioned(
                left: dividerX - handleWidth / 2,
                top: 0,
                bottom: 0,
                width: handleWidth,
                child: RawGestureDetector(
                  key: const ValueKey<String>('before-after-divider-handle'),
                  behavior: HitTestBehavior.opaque,
                  gestures: {
                    _DividerDragRecognizer:
                        GestureRecognizerFactoryWithHandlers<
                          _DividerDragRecognizer
                        >(() => _DividerDragRecognizer(), (recognizer) {
                          recognizer.onUpdate = (details) {
                            // The image stack may be scaled (fit to the
                            // stage, zoomed camera), so convert the pointer
                            // delta from screen pixels to stack pixels.
                            final screenPixelsPerStackPixel =
                                (context.findRenderObject()! as RenderBox)
                                    .getTransformTo(null)
                                    .getMaxScaleOnAxis();
                            _setDividerPosition(
                              (_dividerPosition +
                                      details.delta.dx /
                                          screenPixelsPerStackPixel /
                                          stackWidth)
                                  .clamp(0.0, 1.0),
                            );
                          };
                          recognizer.onEnd = (_) {
                            widget.onDividerChangeEnd?.call(_dividerPosition);
                          };
                        }),
                  },
                  child: Center(
                    child: Container(width: 2, color: EColors.accentGlow),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _controls() {
    final sliderValue = _mode == EBeforeAfterCompareMode.fade
        ? _fadeAmount
        : _dividerPosition;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ELayout.spaceMd,
        vertical: ELayout.spaceXs,
      ),
      child: Row(
        children: [
          _modeControl(),
          ...widget.controlsBeforeSlider,
          if (_mode == EBeforeAfterCompareMode.sideBySide)
            _sideBySideCaptions()
          else ...[
            _sideLabel('OLD'),
            Expanded(
              child: Slider(
                value: sliderValue,
                activeColor: EColors.accent,
                onChanged: _setSliderValue,
                onChangeEnd: _finishSliderChange,
              ),
            ),
            _sideLabel('NEW'),
            SizedBox(
              // Sized for the widest value so the slider track does not
              // resize when the percent goes from 99% to 100%.
              width: '100%'.laidOutWidthIn(context, EText.caption),
              child: Text(
                '${(sliderValue * 100).round()}%',
                style: EText.caption,
                softWrap: false,
                textAlign: TextAlign.right,
              ),
            ),
          ],
          ...widget.controlsAfterSlider,
        ],
      ),
    );
  }

  Widget _sideLabel(String label) {
    return Text(
      label,
      style: EText.label.small.copyWith(
        color: EColors.textMuted,
        fontSize: ELayout.typeSize(10),
        letterSpacing: 0.8,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _sideBySideCaptions() {
    return Expanded(
      child: Row(
        children: [
          Expanded(child: Center(child: _sideLabel('OLD'))),
          Expanded(child: Center(child: _sideLabel('NEW'))),
        ],
      ),
    );
  }

  Widget _modeControl() {
    if (!widget.canSwitchMode) {
      return const Icon(Icons.compare, size: 20, color: EColors.textMuted);
    }
    return IconButton(
      tooltip: _mode.next.label,
      onPressed: _switchMode,
      icon: Icon(_mode.next.icon, color: EColors.textTertiary),
    );
  }

  void _switchMode() {
    final nextMode = _mode.next;
    setState(() => _mode = nextMode);
    widget.onModeChanged?.call(nextMode);
  }

  void _setSliderValue(double value) {
    if (_mode == EBeforeAfterCompareMode.fade) {
      setState(() => _fadeAmount = value);
      widget.onFadeChanged?.call(value);
      return;
    }
    _setDividerPosition(value);
  }

  void _setDividerPosition(double position) {
    setState(() => _dividerPosition = position);
    widget.onDividerChanged?.call(position);
  }

  void _finishSliderChange(double value) {
    if (_mode == EBeforeAfterCompareMode.fade) {
      widget.onFadeChangeEnd?.call(value);
      return;
    }
    widget.onDividerChangeEnd?.call(value);
  }
}

class _ClipLeftOfDivider(final double dividerPosition)
    extends CustomClipper<Rect> {
  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * dividerPosition, size.height);

  @override
  bool shouldReclip(_ClipLeftOfDivider oldClipper) =>
      oldClipper.dividerPosition != dividerPosition;
}

class _DividerDragRecognizer() extends HorizontalDragGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}
