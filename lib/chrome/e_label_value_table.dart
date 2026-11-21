import 'package:material_ui/material_ui.dart';

import '../layout/e_readable_measure.dart';
import '../theme/e_layout.dart';

/// Rows of label → value (or a small control), held to a readable measure
/// so each value stays next to its label. On a wide window the table sits at
/// the left instead of stretching labels and values to opposite edges.
class const ELabelValueTable({
  super.key,
  required final List<Widget> rows,
  final double maxWidth = ELayout.feedContentMaxWidth,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return EReadableMeasure(
      maxWidth: maxWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: rows,
      ),
    );
  }
}
