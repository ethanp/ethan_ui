import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';

extension ContextConfirmation on BuildContext {
  /// Asks before going ahead, with Cancel and a button named [actionLabel],
  /// red when [isDestructive]. False when cancelled or dismissed.
  Future<bool> confirm({
    required String title,
    required String message,
    required String actionLabel,
    bool isDestructive = false,
  }) async {
    final bool? isConfirmed = await showDialog<bool>(
      context: this,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: isDestructive
                ? TextButton.styleFrom(foregroundColor: EColors.danger)
                : null,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
    return isConfirmed ?? false;
  }
}
