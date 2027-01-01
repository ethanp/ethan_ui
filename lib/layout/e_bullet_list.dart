import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_layout.dart';
import '../theme/e_text.dart';
import '../widgets/e_selection_area.dart';

/// Short points as bullets, one per line, spanning the full width it is given
/// (never capped to a readable measure, so it wraps where the neighbouring
/// content does). For a card's explanation, where each point should scan on
/// its own instead of running into a paragraph. Each point's text is
/// selectable; the bullet glyph is not, so copying yields only the text. Inside
/// a screen's [SelectionArea] the text joins that selection; outside one the
/// list provides its own.
class const EBulletList({
  super.key,
  required final List<String> bullets,
  final TextStyle? style,
  final Color bulletColor = EColors.textMuted,

  /// False inside a swipe-to-dismiss or other drag target, where text
  /// selection would compete with the drag.
  final bool selectable = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final TextStyle textStyle = style ?? EText.caption;
    final Widget bulletColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: ELayout.spaceXs,
      children: [
        for (final bullet in bullets)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: ELayout.spaceSm,
            children: [
              SelectionContainer.disabled(
                child: Text('•', style: textStyle.copyWith(color: bulletColor)),
              ),
              Expanded(child: Text(bullet, style: textStyle)),
            ],
          ),
      ],
    );
    if (!selectable || SelectionContainer.maybeOf(context) != null) {
      return bulletColumn;
    }
    return ESelectionArea(child: bulletColumn);
  }
}
