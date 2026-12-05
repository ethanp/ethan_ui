import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_layout.dart';
import '../theme/e_text.dart';
import 'e_surface.dart';

/// Metal side rail with a titled header and scrollable body.
class const ESidePanel({
  super.key,
  required final String title,
  required final Widget child,
  final VoidCallback? onDismiss,

  /// Shows a collapse-to-the-edge button before the close button.
  final VoidCallback? onCollapse,

  /// When null, the panel sizes to its child's intrinsic width.
  final double? width,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final panel = ESurface(
      kind: ESurfaceKind.panel,
      borderRadius: BorderRadius.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _titledRailHeader(),
          Expanded(child: child),
        ],
      ),
    );

    if (width != null) {
      return SizedBox(width: width, child: panel);
    }

    return IntrinsicWidth(child: panel);
  }

  Widget _titledRailHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ELayout.spaceMd,
        ELayout.spaceMd,
        ELayout.spaceXs,
        ELayout.spaceSm,
      ),
      child: Row(
        children: [
          Expanded(child: Text(title, style: EText.sectionTitle)),
          if (onCollapse != null)
            IconButton(
              icon: const Icon(Icons.chevron_right_rounded, size: 20),
              color: EColors.textMuted,
              visualDensity: VisualDensity.compact,
              tooltip: 'Collapse $title',
              onPressed: onCollapse,
            ),
          if (onDismiss != null)
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 18),
              color: EColors.textMuted,
              visualDensity: VisualDensity.compact,
              tooltip: 'Close $title',
              onPressed: onDismiss,
            ),
        ],
      ),
    );
  }
}
