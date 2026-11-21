import 'package:material_ui/material_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';

import '../chrome/e_surface.dart';
import '../theme/e_layout.dart';
import 'e_width_scaled_type.dart';

/// How many tiles sit in a row: the fewest rows that keep each tile at least
/// [minTileWidth], then the fewest columns that still need only that many
/// rows, so the last row is as full as it can be. Five tiles go 1 · 2+2+1 ·
/// 3+2 · 5 across; six go 1 · 2 · 3 · 6.
class const EBalancedRowsColumnCount({
  required final int tileCount,
  required final double minTileWidth,
  required final double gutter,
}) {
  int forWidth(double width) {
    if (tileCount <= 1) return 1;
    var fittingColumns = 1;
    for (var columns = tileCount; columns > 1; columns--) {
      if (tileWidthFor(width, columns) >= minTileWidth) {
        fittingColumns = columns;
        break;
      }
    }
    final int rows = (tileCount / fittingColumns).ceil();
    return (tileCount / rows).ceil();
  }

  double tileWidthFor(double width, int columns) =>
      (width - gutter * (columns - 1)) / columns;
}

/// Tiles that reflow with the width they are given into balanced rows (see
/// [EBalancedRowsColumnCount]). Every tile is the same width, so a short last
/// row keeps the columns above it aligned. Tiles in a row are as tall as the
/// tallest. With [tileTypeScale], each tile's type follows that tile's own
/// width (see [EWidthScaledType]).
///
/// [minTileWidth] is in phone points and grows with [ELayout.typeScale].
/// [sideBySideTileSurface] sets tiles that share a row on their own padded
/// surface, so each reads as one unit; a tile alone in its row stays flat,
/// as a phone's single column needs no panels.
///
/// [trailing] (a caption, a note) fills a short last row's empty columns, so
/// the grid has no hole; when every row is full it sits in a row of its own
/// below the tiles.
///
/// Tiles and [trailing] must not contain a [LayoutBuilder]: rows size to
/// their tallest tile with intrinsic heights.
class const EBalancedRowsTileGrid({
  super.key,
  required final List<Widget> tiles,
  required final double minTileWidth,
  final double gutter = ELayout.spaceLg,
  final EWidthScaledTypeBounds? tileTypeScale,
  final ESurfaceKind? sideBySideTileSurface,
  final Widget? trailing,
}) extends StatelessWidget {
  /// Columns the nearest enclosing grid laid its tiles in; 1 outside a grid.
  /// A tile alone in its row can drop chrome that only helps side-by-side
  /// tiles (a repeated column header, an inset surface).
  static int columnCountOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_EBalancedRowsColumnCountScope>()
          ?.columnCount ??
      1;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columnCount = EBalancedRowsColumnCount(
          tileCount: tiles.length,
          minTileWidth: minTileWidth * ELayout.typeScale,
          gutter: gutter,
        );
        final int columns = columnCount.forWidth(constraints.maxWidth);
        return _EBalancedRowsColumnCountScope(
          columnCount: columns,
          child: _tileRows(
            columns: columns,
            tileWidth: columnCount.tileWidthFor(constraints.maxWidth, columns),
          ),
        );
      },
    );
  }

  static const _sideBySideTilePadding = EdgeInsets.all(ELayout.spaceMd);

  Widget _tileRows({required int columns, required double tileWidth}) {
    final bool onSurfaces = sideBySideTileSurface != null && columns > 1;
    final double contentWidth = onSurfaces
        ? tileWidth - _sideBySideTilePadding.horizontal
        : tileWidth;
    final List<Widget> scaledTiles = tiles.mapL((tile) {
      final Widget scaledTile = tileTypeScale == null
          ? tile
          : EWidthScaledType.forKnownWidth(
              bounds: tileTypeScale!,
              width: contentWidth,
              child: tile,
            );
      if (!onSurfaces) return scaledTile;
      return ESurface(
        kind: sideBySideTileSurface!,
        padding: _sideBySideTilePadding,
        child: scaledTile,
      );
    });
    final bool lastRowIsShort = scaledTiles.length % columns != 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gutter,
      children: [
        for (var start = 0; start < scaledTiles.length; start += columns)
          _row(
            scaledTiles.sublist(
              start,
              (start + columns).clamp(0, scaledTiles.length),
            ),
            columns: columns,
            tileWidth: tileWidth,
          ),
        if (trailing != null && !lastRowIsShort) trailing!,
      ],
    );
  }

  /// A short last row's empty columns hold [trailing], or stay empty.
  Widget _row(
    List<Widget> rowTiles, {
    required int columns,
    required double tileWidth,
  }) {
    if (columns == 1) return rowTiles.single;
    if (rowTiles.length < columns) {
      return _shortLastRow(rowTiles, tileWidth: tileWidth);
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gutter,
        children: rowTiles.mapL((tile) => Expanded(child: tile)),
      ),
    );
  }

  /// Tiles keep the full rows' width so their columns line up above.
  Widget _shortLastRow(List<Widget> rowTiles, {required double tileWidth}) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gutter,
        children: [
          ...rowTiles.mapL((tile) => SizedBox(width: tileWidth, child: tile)),
          Expanded(child: trailing ?? const SizedBox()),
        ],
      ),
    );
  }
}

class const _EBalancedRowsColumnCountScope({
  required final int columnCount,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_EBalancedRowsColumnCountScope oldWidget) =>
      oldWidget.columnCount != columnCount;
}
