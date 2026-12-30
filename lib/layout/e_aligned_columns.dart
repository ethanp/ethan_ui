import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A list's measured columns, shared by its headers and rows.
///
/// Column IDs and measured widths belong to the caller. A missing cell keeps
/// its column's space so optional contents do not shift neighboring cells.
class const EAlignedColumns<ColumnId>({
  required final Map<ColumnId, double> widths,
  required final double gap,
}) {
  /// Scale the measured widths proportionally after reserving the gaps.
  EAlignedColumns<ColumnId> fittedTo(double availableWidth) {
    final double measuredWidth = widths.values.fold(
      0.0,
      (sum, width) => sum + width,
    );
    if (measuredWidth == 0) return this;
    final double room = math.max(
      0.0,
      availableWidth - gap * math.max(0, widths.length - 1),
    );
    if (room >= measuredWidth) return this;
    return EAlignedColumns(
      widths: {
        for (final MapEntry(key: column, value: width) in widths.entries)
          column: width * (room / measuredWidth),
      },
      gap: gap,
    );
  }

  double lineWidth(List<ColumnId> columns) {
    return columns.fold(0.0, (sum, column) => sum + widths[column]!) +
        gap * math.max(0, columns.length - 1);
  }

  /// The slots for one line, in the same order used by [lineWidth].
  List<Widget> line(
    List<ColumnId> columns,
    Map<ColumnId, Widget?> cells, {
    double? height,
  }) {
    return [
      for (final (index, column) in columns.indexed) ...[
        if (index > 0) SizedBox(width: gap),
        SizedBox(width: widths[column]!, height: height, child: cells[column]),
      ],
    ];
  }
}
