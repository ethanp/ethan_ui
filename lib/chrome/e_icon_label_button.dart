import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_layout.dart';
import '../theme/e_text.dart';

/// A quiet, compact button for a top bar: a small icon beside its name.
class const EIconLabelButton({
  super.key,
  required final IconData icon,
  required final String label,

  /// Null disables the button.
  required final VoidCallback? onPressed,
  final String? tooltip,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final Widget button = TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: EColors.textTertiary,
        textStyle: EText.label.medium,
        iconSize: ELayout.typeSize(16),
        padding: const EdgeInsets.symmetric(horizontal: ELayout.spaceSm),
        minimumSize: Size(0, ELayout.typeSize(30)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label, maxLines: 1, softWrap: false),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
