import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_dithered_gradient.dart';
import '../theme/e_layout.dart';
import '../theme/e_text.dart';

class const EEmptyState({
  super.key,
  required final String title,
  required final String message,
  final IconData? icon,
  final Widget? action,

  /// For a screen that reads in another type than the shared one.
  final TextStyle? titleStyle,
  final TextStyle? messageStyle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _ScaleDownToFit(
      child: Padding(
        padding: const EdgeInsets.all(ELayout.spaceXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              _EmptyStateIcon(icon: icon!),
              ELayout.vSpace.xl,
            ],
            Text(
              title,
              style: titleStyle ?? EText.headline.medium,
              textAlign: TextAlign.center,
            ),
            ELayout.vSpace.lg,
            Text(
              message,
              style: messageStyle ?? EText.body.medium,
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[ELayout.vSpace.xl, action!],
          ],
        ),
      ),
    );
  }
}

/// Rounded badge behind an empty/loading state's icon: a faint accent wash,
/// dithered because a 5-10% alpha gradient bands badly on the dark backdrop.
class const _AccentWashBadge({required final Widget child})
    extends StatelessWidget {
  static final LinearGradient _accentWash = LinearGradient(
    colors: [
      EColors.accent.withValues(alpha: 0.1),
      EColors.accent.withValues(alpha: 0.05),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: ELayout.borderRadiusXl,
      child: Stack(
        children: [
          Positioned.fill(child: EDitheredGradient(gradient: _accentWash)),
          Padding(padding: const EdgeInsets.all(ELayout.spaceXl), child: child),
        ],
      ),
    );
  }
}

class const _EmptyStateIcon({required final IconData icon})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _AccentWashBadge(child: Icon(icon, size: 48, color: EColors.accent));
  }
}

class const ELoadingState({super.key, final String? message})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _ScaleDownToFit(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _AccentWashBadge(child: CircularProgressIndicator()),
          if (message != null) ...[
            ELayout.vSpace.lg,
            Text(
              message!,
              style: EText.body.medium,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

class const _ScaleDownToFit({required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final Widget bounded = constraints.hasBoundedWidth
            ? ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                child: child,
              )
            : child;
        if (!constraints.hasBoundedHeight || !constraints.hasBoundedWidth) {
          return bounded;
        }
        return FittedBox(fit: BoxFit.scaleDown, child: bounded);
      },
    );
  }
}
