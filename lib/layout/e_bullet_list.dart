import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_layout.dart';
import '../theme/e_text.dart';
import 'e_readable_measure.dart';

/// Short points as bullets, one per line, held to a readable measure. For a
/// card's explanation, where each point should scan on its own instead of
/// running into a paragraph.
class const EBulletList({
  super.key,
  required final List<String> bullets,
  final TextStyle? style,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final TextStyle textStyle = style ?? EText.caption;
    return EReadableMeasure(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: ELayout.spaceXs,
        children: [
          for (final bullet in bullets)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: ELayout.spaceSm,
              children: [
                Text('•', style: textStyle.copyWith(color: EColors.textMuted)),
                Expanded(child: Text(bullet, style: textStyle)),
              ],
            ),
        ],
      ),
    );
  }
}
