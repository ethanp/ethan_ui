import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_text.dart';

class const ETab({
  required final IconData icon,
  required final String label,
  final ETabBadge? badge,
});

/// Why a tab's badge is there, which sets its color.
enum ETabBadgeMeaning({required final Color color}) {
  inProgress(color: EColors.accent),
  needsAttention(color: EColors.danger),
}

/// How many things wait in a tab, drawn on the corner of its icon. A zero
/// [count] draws nothing.
class const ETabBadge({
  required final int count,
  required final ETabBadgeMeaning meaning,
});

class const ETabBar({
  super.key,
  required final List<ETab> tabs,
  required final int selectedIndex,
  required final ValueChanged<int> onSelected,
}) extends StatelessWidget {
  static const height = 56.0;
  static const bottomPadding = 10.0;
  static const iconSize = 30.0;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withNoTextScaling(
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: EColors.frostFill,
              border: Border(
                top: BorderSide(
                  color: EColors.border.withValues(alpha: 0.45),
                  width: 0,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.only(bottom: bottomPadding),
              child: SizedBox(
                height: height,
                child: Row(
                  children: [
                    for (var tabIndex = 0; tabIndex < tabs.length; tabIndex++)
                      Expanded(
                        child: _ETabButton(
                          tab: tabs[tabIndex],
                          selected: tabIndex == selectedIndex,
                          onSelected: () => onSelected(tabIndex),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _ETabButton({
  required final ETab tab,
  required final bool selected,
  required final VoidCallback onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = selected ? EColors.accent : EColors.textMuted;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onSelected,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(child: Center(child: _iconWithBadge(color))),
          Text(
            tab.label,
            style: EText.body.tiny.copyWith(
              fontWeight: EText.emphasisWeight,
              height: 1,
              color: color,
            ),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  Widget _iconWithBadge(Color iconColor) {
    final icon = Icon(tab.icon, size: ETabBar.iconSize, color: iconColor);
    final ETabBadge? badge = tab.badge;
    if (badge == null || badge.count == 0) return icon;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        Positioned(
          left: ETabBar.iconSize - 8,
          top: -3,
          child: Badge.count(
            count: badge.count,
            backgroundColor: badge.meaning.color,
            textColor: EColors.background,
          ),
        ),
      ],
    );
  }
}
