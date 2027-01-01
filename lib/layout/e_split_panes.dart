import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_layout.dart';
import '../widgets/e_selection_area.dart';

/// Which pane keeps a set (draggable) width; the other takes the rest.
enum ESplitPaneSide() {
  left,
  right,
}

/// How a left-sized pane grows as the window widens, until it is dragged:
/// first the left pane up to [leftComfortWidth], then the right pane up to
/// [rightComfortWidth], then the left pane again.
class const ESplitPaneGrowth({
  required final double leftComfortWidth,
  required final double rightComfortWidth,
});

/// What the panes are and what a narrow window shows.
enum ESplitPanesKind() {
  /// A list beside the selected item's detail. Each pane scrolls itself; a
  /// narrow window shows only the left (list) pane, and selecting opens the
  /// detail as its own page.
  browse,

  /// Two columns of content, such as results beside the inputs that drive
  /// them. Each column scrolls on its own when wide; a narrow window stacks
  /// the left column over the right in one scroll.
  columns,
}

/// Two panes side by side once the window is at least [breakpoint] wide,
/// one of them a set width the divider drags. Below it, [kind] decides.
class const ESplitPanes({
  super.key,
  required final ESplitPanesKind kind,
  required final Widget left,
  required final Widget right,
  final double breakpoint = defaultBreakpoint,
  final ESplitPaneSide sizedSide = ESplitPaneSide.right,
  final double initialSizedWidth = 320,

  /// Caps the sized pane. When null, a right-sized pane uses [maxRightWidth]
  /// and 40% of the split. A set value skips the 40% cap.
  final double? maxSizedWidth,

  /// With a left-sized pane, width follows this until the divider is
  /// dragged.
  final ESplitPaneGrowth? growth,

  /// Padding around each column's scroll ([ESplitPanesKind.columns]).
  final EdgeInsets columnPadding = EdgeInsets.zero,
}) extends StatefulWidget {
  static const defaultBreakpoint = 900.0;
  static const minRightWidth = 260.0;
  static const maxRightWidth = 480.0;
  static const minLeftWidth = 440.0;
  static const dividerHitWidth = 8.0;

  /// Whether a window this wide shows both panes. For decisions made outside
  /// the split, such as whether selecting a row opens a page.
  static bool showsBothPanes(
    BuildContext context, {
    double breakpoint = defaultBreakpoint,
  }) => MediaQuery.sizeOf(context).width >= breakpoint;

  @override
  State<ESplitPanes> createState() => _ESplitPanesState();
}

class _ESplitPanesState() extends State<ESplitPanes> {
  final _splitKey = GlobalKey();
  late double _sizedWidth = widget.initialSizedWidth;
  bool _userDragged = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < widget.breakpoint) return _narrowLayout();
        return _sideBySide(constraints.maxWidth);
      },
    );
  }

  Widget _narrowLayout() {
    return switch (widget.kind) {
      ESplitPanesKind.browse => widget.left,
      ESplitPanesKind.columns => SingleChildScrollView(
        padding: widget.columnPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: ELayout.spaceLg,
          children: [_ownSelection(widget.left), _ownSelection(widget.right)],
        ),
      ),
    };
  }

  Widget _sideBySide(double totalWidth) {
    final bool leftIsSized = widget.sizedSide == ESplitPaneSide.left;
    final sizedPane = SizedBox(
      width: _resolveSizedWidth(totalWidth),
      child: _pane(leftIsSized ? widget.left : widget.right),
    );
    final expandingPane = Expanded(
      child: _pane(leftIsSized ? widget.right : widget.left),
    );
    final divider = _ResizeDivider(onDragAt: _setSizedWidthFromPointer);
    return Row(
      key: _splitKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: leftIsSized
          ? [sizedPane, divider, expandingPane]
          : [expandingPane, divider, sizedPane],
    );
  }

  /// Columns scroll on their own; browse panes bring their own scrolling.
  Widget _pane(Widget content) {
    return switch (widget.kind) {
      ESplitPanesKind.browse => content,
      ESplitPanesKind.columns => SingleChildScrollView(
        padding: widget.columnPadding,
        child: _ownSelection(content),
      ),
    };
  }

  /// Each column selects on its own: one scope over both would order lines
  /// by position, so a drag in one column would run into the other. Controls
  /// inside keep their taps and drags; only text is selectable.
  Widget _ownSelection(Widget column) {
    return Builder(
      builder: (context) {
        if (SelectionContainer.maybeOf(context) != null) return column;
        return ESelectionArea(child: column);
      },
    );
  }

  void _setSizedWidthFromPointer(Offset globalPosition) {
    final box = _splitKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final double localX = box.globalToLocal(globalPosition).dx;
    final double proposed = widget.sizedSide == ESplitPaneSide.left
        ? localX
        : box.size.width - localX;
    setState(() {
      _userDragged = true;
      _sizedWidth = _clampToAvailable(box.size.width, proposed);
    });
  }

  double _resolveSizedWidth(double totalWidth) {
    final ESplitPaneGrowth? growth = widget.growth;
    if (widget.sizedSide == ESplitPaneSide.left &&
        !_userDragged &&
        growth != null) {
      return _leftWidthForGrowth(totalWidth, growth);
    }
    return _clampToAvailable(totalWidth, _sizedWidth);
  }

  double _leftWidthForGrowth(double totalWidth, ESplitPaneGrowth growth) {
    const divider = ESplitPanes.dividerHitWidth;
    const minRight = ESplitPanes.minRightWidth;
    const minLeft = ESplitPanes.minLeftWidth;
    final double leftComfort = math.max(minLeft, growth.leftComfortWidth);
    final double rightComfort = math.max(minRight, growth.rightComfortWidth);
    final double maxLeft = totalWidth - minRight - divider;
    if (maxLeft <= minLeft) return minLeft;

    final double leftComfortReachedAt = leftComfort + minRight + divider;
    if (totalWidth <= leftComfortReachedAt) {
      return (totalWidth - minRight - divider).clamp(minLeft, maxLeft);
    }
    final double rightComfortReachedAt = leftComfort + rightComfort + divider;
    if (totalWidth <= rightComfortReachedAt) {
      return leftComfort.clamp(minLeft, maxLeft);
    }
    return (totalWidth - rightComfort - divider).clamp(minLeft, maxLeft);
  }

  double _clampToAvailable(double totalWidth, double proposed) {
    final double minSized = widget.sizedSide == ESplitPaneSide.left
        ? ESplitPanes.minLeftWidth
        : ESplitPanes.minRightWidth;
    return proposed.clamp(
      minSized,
      math.max(minSized, _maxSizedWidth(totalWidth)),
    );
  }

  double _maxSizedWidth(double totalWidth) {
    if (widget.sizedSide == ESplitPaneSide.left) {
      return totalWidth -
          ESplitPanes.minRightWidth -
          ESplitPanes.dividerHitWidth;
    }
    final double maxForLeft =
        totalWidth - ESplitPanes.minLeftWidth - ESplitPanes.dividerHitWidth;
    if (widget.maxSizedWidth != null) {
      return math.min(widget.maxSizedWidth!, maxForLeft);
    }
    return math.min(
      ESplitPanes.maxRightWidth,
      math.min(totalWidth * 0.4, maxForLeft),
    );
  }
}

class const _ResizeDivider({
  required final void Function(Offset globalPosition) onDragAt,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: (details) => onDragAt(details.globalPosition),
        child: SizedBox(
          width: ESplitPanes.dividerHitWidth,
          child: Center(child: Container(width: 1, color: EColors.border)),
        ),
      ),
    );
  }
}
