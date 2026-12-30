import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_layout.dart';
import '../theme/e_text.dart';

/// What the hovered or selected point is, in a small box at the top center of
/// the chart. Goes above the chart in a [Stack].
class const EChartHoverCaption(final String text, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: Padding(
      padding: const EdgeInsets.only(top: 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: EColors.backgroundLift.withValues(alpha: 0.92),
          borderRadius: ELayout.borderRadiusSm,
          border: Border.all(color: EColors.border),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Text(text, style: EText.caption.inChartFont),
        ),
      ),
    ),
  );
}
