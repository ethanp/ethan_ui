import 'dart:math';
import 'dart:ui' show ClipOp;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../chrome/e_surface.dart';
import '../theme/e_colors.dart';
import '../theme/e_layout.dart';
import '../theme/e_text.dart';
import 'e_selection_area.dart';

/// Titled section: a thin outline with [title] set into its top line, like a
/// console frame, and [status] (a short state or figure such as an
/// `EStatusDot`; controls belong in [child]) set into the same line at the
/// trailing end. An optional [subtitle] leads the body, then [child].
///
/// The panel's text is selectable; inside an existing selection scope it joins
/// that one instead of nesting another.
class const EPanel({
  super.key,
  required final String title,
  required final Widget child,
  final Widget? status,
  final String? subtitle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final Widget frame = _TitledOutline(
      title: Text(
        title.toUpperCase(),
        semanticsLabel: title,
        style: EText.frameTitle,
      ),
      status: status,
      body: subtitle == null
          ? child
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(subtitle!, style: EText.section),
                ELayout.vSpace.sm,
                child,
              ],
            ),
    );
    if (SelectionContainer.maybeOf(context) != null) return frame;
    return ESelectionArea(child: frame);
  }
}

enum _FrameSlot() {
  title,
  status,
  body,
}

class const _TitledOutline({
  required final Widget title,
  required final Widget? status,
  required final Widget body,
}) extends SlottedMultiChildRenderObjectWidget<_FrameSlot, RenderBox> {
  @override
  Iterable<_FrameSlot> get slots => _FrameSlot.values;

  @override
  Widget? childForSlot(_FrameSlot slot) => switch (slot) {
    _FrameSlot.title => title,
    _FrameSlot.status => status,
    _FrameSlot.body => body,
  };

  @override
  _RenderTitledOutline createRenderObject(BuildContext context) =>
      _RenderTitledOutline();
}

/// The title and status straddle the top line, which is left unpainted behind
/// them: the panel has no fill to cover the line with.
class _RenderTitledOutline()
    extends RenderBox
    with SlottedContainerRenderObjectMixin<_FrameSlot, RenderBox> {
  static const _sidePadding = ELayout.spaceMd;
  static const _bottomPadding = ELayout.spaceMd;
  static const _labelInset = ELayout.spaceLg;
  static const _lineGap = 6.0;
  static const _bodyGap = 6.0;

  RenderBox? get _title => childForSlot(_FrameSlot.title);
  RenderBox? get _status => childForSlot(_FrameSlot.status);
  RenderBox? get _body => childForSlot(_FrameSlot.body);

  Size _layoutFrame(BoxConstraints constraints, ChildLayouter layoutChild) {
    final double width = constraints.maxWidth;
    final double labelRoom = max(0, width - _labelInset * 2);
    final Size statusSize = _status == null
        ? Size.zero
        : layoutChild(_status!, BoxConstraints(maxWidth: labelRoom));
    final double titleRoom = _status == null
        ? labelRoom
        : max(0, labelRoom - statusSize.width - _lineGap * 3);
    final Size titleSize = layoutChild(
      _title!,
      BoxConstraints(maxWidth: titleRoom),
    );
    final double bodyWidth = max(0, width - _sidePadding * 2);
    final Size bodySize = layoutChild(
      _body!,
      BoxConstraints(
        minWidth: constraints.minWidth == width ? bodyWidth : 0,
        maxWidth: bodyWidth,
      ),
    );
    final double labelHeight = max(titleSize.height, statusSize.height);
    return constraints.constrain(
      Size(width, labelHeight + _bodyGap + bodySize.height + _bottomPadding),
    );
  }

  @override
  void performLayout() {
    size = _layoutFrame(constraints, ChildLayoutHelper.layoutChild);
    final double labelHeight = _labelHeight;
    _offsetOf(_title!).offset = Offset(
      _labelInset,
      (labelHeight - _title!.size.height) / 2,
    );
    if (_status != null) {
      _offsetOf(_status!).offset = Offset(
        size.width - _labelInset - _status!.size.width,
        (labelHeight - _status!.size.height) / 2,
      );
    }
    _offsetOf(_body!).offset = Offset(_sidePadding, labelHeight + _bodyGap);
  }

  double get _labelHeight =>
      max(_title!.size.height, _status?.size.height ?? 0);

  BoxParentData _offsetOf(RenderBox child) =>
      child.parentData! as BoxParentData;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _layoutFrame(constraints, ChildLayoutHelper.dryLayoutChild);

  @override
  double computeMinIntrinsicWidth(double height) => max(
    _body!.getMinIntrinsicWidth(height) + _sidePadding * 2,
    _labelsWidth((label) => label.getMinIntrinsicWidth(height)),
  );

  @override
  double computeMaxIntrinsicWidth(double height) => max(
    _body!.getMaxIntrinsicWidth(height) + _sidePadding * 2,
    _labelsWidth((label) => label.getMaxIntrinsicWidth(height)),
  );

  double _labelsWidth(double Function(RenderBox label) widthOf) =>
      _labelInset * 2 +
      widthOf(_title!) +
      (_status == null ? 0 : widthOf(_status!) + _lineGap * 3);

  @override
  double computeMinIntrinsicHeight(double width) =>
      getDryLayout(BoxConstraints.tightFor(width: width)).height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  void paint(PaintingContext context, Offset offset) {
    _paintOutlineBrokenAtLabels(context.canvas, offset);
    for (final RenderBox child in children) {
      context.paintChild(child, offset + _offsetOf(child).offset);
    }
  }

  void _paintOutlineBrokenAtLabels(Canvas canvas, Offset offset) {
    final double lineY = _labelHeight / 2;
    canvas.save();
    for (final RenderBox label in [_title!, ?_status]) {
      final Rect labelRect = (offset + _offsetOf(label).offset) & label.size;
      canvas.clipRect(
        Rect.fromLTRB(
          labelRect.left - _lineGap,
          labelRect.top,
          labelRect.right + _lineGap,
          labelRect.bottom,
        ),
        clipOp: ClipOp.difference,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          0,
          lineY,
          size.width,
          size.height,
        ).shift(offset).deflate(ESurface.borderWidth / 2),
        const Radius.circular(ESurface.outlineRadius),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ESurface.borderWidth
        ..color = EColors.border,
    );
    canvas.restore();
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final RenderBox child in children) {
      final bool hit = result.addWithPaintOffset(
        offset: _offsetOf(child).offset,
        position: position,
        hitTest: (result, transformed) =>
            child.hitTest(result, position: transformed),
      );
      if (hit) return true;
    }
    return false;
  }
}
