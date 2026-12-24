import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_layout.dart';
import '../theme/e_motion.dart';
import '../theme/e_text.dart';
import 'e_surface.dart';

class const ESegment({
  required final IconData icon,
  required final String label,

  /// How many things in this segment need attention, drawn as a red
  /// badge after the label, or beside an icon that sits above it. Zero draws
  /// no badge.
  final int alertCount = 0,
});

/// Compact frosted segmented control for companion bars.
///
/// When [expand] is true (default), segments share the parent width equally —
/// use in bottom bars. When a label would not fit beside its icon, every icon
/// goes above its label. When [expand] is false, the control sizes to its
/// labels.
class const ESegmentedControl({
  super.key,
  required final List<ESegment> segments,
  required final int selectedIndex,
  required final ValueChanged<int> onSelected,

  /// If true, segments expand equally to fill the parent. If false, each
  /// segment sizes to its icon + label.
  final bool expand = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ESurface(
      kind: ESurfaceKind.inset,
      padding: const EdgeInsets.all(ELayout.spaceXs),
      borderRadius: ELayout.borderRadiusLg,
      child: expand
          ? LayoutBuilder(
              builder: (context, constraints) => Row(
                children: _segmentButtons(
                  iconAboveLabel: !_labelsFitBesideIcons(
                    context,
                    segmentWidth: constraints.maxWidth / segments.length,
                  ),
                ),
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: _segmentButtons(iconAboveLabel: false),
            ),
    );
  }

  bool _labelsFitBesideIcons(
    BuildContext context, {
    required double segmentWidth,
  }) {
    final double widestLabel = segments
        .map((segment) => segment.label)
        .widestLaidOutWidth(
          EText.section,
          textScaler: MediaQuery.textScalerOf(context),
        );
    return widestLabel <=
        segmentWidth -
            _SegmentButton.horizontalPadding * 2 -
            _SegmentButton.iconSize -
            ELayout.spaceSm -
            (segments.any((segment) => segment.alertCount > 0)
                ? _SegmentButton.alertBadgeRoom
                : 0);
  }

  List<Widget> _segmentButtons({required bool iconAboveLabel}) => [
    for (final (index, segment) in segments.indexed)
      if (expand)
        Expanded(
          child: _segmentButton(index, segment, iconAboveLabel: iconAboveLabel),
        )
      else
        _segmentButton(index, segment, iconAboveLabel: iconAboveLabel),
  ];

  Widget _segmentButton(
    int index,
    ESegment segment, {
    required bool iconAboveLabel,
  }) => _SegmentButton(
    segment: segment,
    selected: selectedIndex == index,
    expand: expand,
    iconAboveLabel: iconAboveLabel,
    onActivated: () => onSelected(index),
  );
}

class const _SegmentButton({
  required final ESegment segment,
  required final bool selected,
  required final bool expand,
  required final bool iconAboveLabel,
  required final VoidCallback onActivated,
}) extends StatelessWidget {
  static const iconSize = 18.0;
  static const horizontalPadding = 10.0;

  /// A two-digit badge and the gap before it.
  static const alertBadgeRoom = 32.0;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      segment.label,
      maxLines: 1,
      softWrap: false,
      overflow: expand ? TextOverflow.ellipsis : TextOverflow.visible,
      style: EText.section.copyWith(
        color: selected ? EColors.textPrimary : EColors.textMuted,
      ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onActivated,
        borderRadius: ELayout.borderRadiusMd,
        child: AnimatedContainer(
          duration: EMotion.standard,
          curve: EMotion.curve,
          width: expand ? double.infinity : null,
          padding: iconAboveLabel
              ? const EdgeInsets.symmetric(horizontal: 4, vertical: 6)
              : const EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: 10,
                ),
          decoration: BoxDecoration(
            color: selected
                ? EColors.accent.withValues(alpha: 0.22)
                : Colors.transparent,
            borderRadius: ELayout.borderRadiusMd,
          ),
          child: iconAboveLabel
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _icon(),
                        if (segment.alertCount > 0)
                          Positioned(
                            left: iconSize,
                            top: -4,
                            child: _alertBadge(),
                          ),
                      ],
                    ),
                    label,
                  ],
                )
              : Row(
                  mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _icon(),
                    ELayout.hSpace.sm,
                    if (expand) Flexible(child: label) else label,
                    if (segment.alertCount > 0) ...[
                      ELayout.hSpace.sm,
                      _alertBadge(),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  Widget _icon() => Icon(
    segment.icon,
    size: iconSize,
    color: selected ? EColors.accentGlow : EColors.textMuted,
  );

  Widget _alertBadge() => Badge.count(
    count: segment.alertCount,
    backgroundColor: EColors.danger,
    textColor: EColors.background,
  );
}

/// Frosted bottom bar wrapping a centered [ESegmentedControl].
class const EFrostedBottomBar({super.key, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return EFrostedFill(
      edge: EFrostEdge.bottom,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: child,
        ),
      ),
    );
  }
}
