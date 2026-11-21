import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/e_layout.dart';
import 'e_width_scaled_type.dart';

/// One labeled row of [EAlignedFigureColumns]: a figure per column.
class const EFigureRow({
  required final String label,
  required final List<Widget> figures,
});

/// A label column sized to its widest label as [Text] will draw it (inherited
/// style and system text size included), then right-aligned figure
/// columns capped at [maxFigureColumnWidth], so figures stay beside their
/// labels however wide the table is given. Width left over sits to the right.
///
/// [labelStyle] (also used for [columnHeaders]) is used as given; scale it
/// with [EWidthScaledType.of] first. [maxFigureColumnWidth] is in phone points
/// and grows with [ELayout.typeScale] and the enclosing [EWidthScaledType].
/// [labelsToAlignWith] widens the label column to fit labels this table does
/// not show, so stacked tables with different rows line up.
class const EAlignedFigureColumns({
  super.key,
  required final List<EFigureRow> rows,
  required final TextStyle labelStyle,
  final List<String> columnHeaders = const [],
  final List<String> labelsToAlignWith = const [],
  final double maxFigureColumnWidth = 120,
  final double rowSpacing = ELayout.spaceXs,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final double labelColumnWidth =
        [...rows.map((row) => row.label), ...labelsToAlignWith]
            .widestLaidOutWidth(
              DefaultTextStyle.of(context).style.merge(labelStyle),
              textScaler: MediaQuery.textScalerOf(context),
            )
            .ceilToDouble();
    final double figureColumnWidth = EWidthScaledType.of(context)
        .length(maxFigureColumnWidth * ELayout.typeScale);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: rowSpacing,
      children: [
        if (columnHeaders.isNotEmpty)
          _alignedRow(
            labelColumnWidth: labelColumnWidth,
            figureColumnWidth: figureColumnWidth,
            label: '',
            figures: columnHeaders.mapL(
              (header) => Text(header, style: labelStyle),
            ),
          ),
        for (final row in rows)
          _alignedRow(
            labelColumnWidth: labelColumnWidth,
            figureColumnWidth: figureColumnWidth,
            label: row.label,
            figures: row.figures,
          ),
      ],
    );
  }

  /// A figure too wide for its capped column shrinks rather than overflow.
  Widget _alignedRow({
    required double labelColumnWidth,
    required double figureColumnWidth,
    required String label,
    required List<Widget> figures,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        SizedBox(
          width: labelColumnWidth,
          child: Text(label, style: labelStyle, maxLines: 1),
        ),
        for (final figure in figures)
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: figureColumnWidth),
              child: SizedBox(
                width: double.infinity,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(fit: BoxFit.scaleDown, child: figure),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
