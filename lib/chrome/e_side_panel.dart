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

  /// Shows a fold button before the close button: the host shrinks the
  /// panel to its title bar.
  final VoidCallback? onFold,

  /// When null, the panel sizes to its child's intrinsic width.
  final double? width,

  /// Takes only the height its header and [child] need, up to the incoming
  /// maximum, instead of all of it. [child] must size itself (a
  /// shrink-wrapped list).
  final bool heightFitsContent = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final panel = ESurface(
      kind: ESurfaceKind.panel,
      borderRadius: BorderRadius.zero,
      child: Column(
        mainAxisSize: heightFitsContent ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _titledRailHeader(),
          if (heightFitsContent)
            Flexible(child: child)
          else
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
          if (onFold != null)
            IconButton(
              icon: const Icon(Icons.expand_less_rounded, size: 20),
              color: EColors.textMuted,
              visualDensity: VisualDensity.compact,
              tooltip: 'Fold $title',
              onPressed: onFold,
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
