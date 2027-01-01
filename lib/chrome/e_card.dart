import 'package:material_ui/material_ui.dart';

import '../theme/e_layout.dart';
import 'e_surface.dart';
import '../widgets/e_selection_area.dart';

/// A padded [ESurface]. Raised ([ESurfaceKind.panel]) by default; pass
/// [ESurfaceKind.row] for a flat card inside a dense list.
///
/// The card's text is selectable, and a selection stays inside the card: one
/// [SelectionArea] above side-by-side cards would order their lines by
/// position and let a drag jump into the neighbouring card. A card inside an
/// existing selection scope joins it instead of nesting another. A card with
/// [onActivated] is not selectable: selection would claim the tap before the
/// card's own tap handler.
class const ECard({
  super.key,
  required final Widget child,
  final ESurfaceKind kind = ESurfaceKind.panel,
  final EdgeInsetsGeometry? padding = const EdgeInsets.all(ELayout.spaceLg),
  final EdgeInsetsGeometry? margin,
  final VoidCallback? onActivated,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final Widget cardSurface = ESurface(
      kind: kind,
      padding: padding,
      margin: margin,
      onActivated: onActivated,
      selectable: false,
      child: child,
    );
    if (onActivated != null || SelectionContainer.maybeOf(context) != null) {
      return cardSurface;
    }
    return ESelectionArea(child: cardSurface);
  }
}
