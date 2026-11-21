import 'package:material_ui/material_ui.dart';

import '../theme/e_layout.dart';
import '../theme/e_text.dart';
import 'e_status_chip.dart';
import 'e_surface.dart';

/// Accent-tinted action plate: icon + title + optional subtitle / chip.
class ETintedAction extends StatelessWidget {
  const new({
    super.key,
    required this.accent,
    required this.icon,
    required this.title,
    this.onActivated,
    this.subtitle,
    this.chipLabel,
    this.chipTone,
    this.trailing,
    this.live = false,
  }) : compact = false,
       iconOnly = false;

  /// Dense list-row plate (title + subtitle, no status chip hang).
  const new compact({
    super.key,
    required this.accent,
    required this.icon,
    required this.title,
    this.onActivated,
    this.subtitle,
    this.trailing,
    this.live = false,
  }) : compact = true,
       iconOnly = false,
       chipLabel = null,
       chipTone = null;

  /// Slimmest plate for tight rows: just the icon; [title] (and [subtitle])
  /// surface as a tooltip.
  const new iconOnly({
    super.key,
    required this.accent,
    required this.icon,
    required this.title,
    this.onActivated,
    this.subtitle,
    this.live = false,
  }) : compact = true,
       iconOnly = true,
       trailing = null,
       chipLabel = null,
       chipTone = null;

  final Color accent;
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onActivated;
  final String? chipLabel;
  final EStatusTone? chipTone;
  final Widget? trailing;
  final bool live;
  final bool compact;
  final bool iconOnly;

  static const compactVerticalPadding = 10.0;

  /// Outer height of a compact plate with a title and subtitle.
  ///
  /// Includes the tinted border, which [Ink] pads inside the header slot.
  static double compactPlateHeight(TextScaler textScaler) {
    return ESurface.borderWidth * 2 +
        compactVerticalPadding * 2 +
        _lineHeight(_compactTitleStyle, textScaler) +
        ELayout.spaceXs +
        _lineHeight(_compactSubtitleStyle, textScaler);
  }

  static TextStyle get _compactTitleStyle => EText.label.small.copyWith(
    letterSpacing: 0.2,
    height: 1.15,
  );

  static TextStyle get _compactSubtitleStyle => EText.caption.copyWith(
    fontSize: ELayout.typeSize(11),
    height: 1.15,
  );

  static double _lineHeight(TextStyle style, TextScaler textScaler) {
    final painter = TextPainter(
      text: TextSpan(text: 'Ag', style: style),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    return painter.height.ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final plate = ESurface(
      kind: ESurfaceKind.tinted,
      accent: accent,
      attention: live,
      onActivated: onActivated,
      padding: EdgeInsets.symmetric(
        horizontal: ELayout.spaceMd,
        vertical: compact ? compactVerticalPadding : ELayout.spaceMd,
      ),
      child: iconOnly
          ? _iconOnlyBody()
          : compact
          ? _compactBody()
          : _comfortableBody(),
    );
    if (!iconOnly) return plate;
    return Tooltip(
      message: subtitle == null || subtitle!.isEmpty
          ? title
          : '$title · $subtitle',
      child: plate,
    );
  }

  Widget _iconOnlyBody() {
    return SizedBox(
      height: 44,
      child: Center(child: Icon(icon, size: 16, color: accent)),
    );
  }

  Widget _comfortableBody() {
    final showChip = chipLabel != null && chipTone != null;
    final showSubtitle = subtitle != null && subtitle!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: accent),
            const SizedBox(width: ELayout.spaceSm),
            Expanded(
              child: Text(
                title,
                style: EText.section.copyWith(color: accent),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: ELayout.spaceSm),
              trailing!,
            ],
          ],
        ),
        if (showSubtitle || showChip) ...[
          const SizedBox(height: ELayout.spaceSm),
          Row(
            children: [
              if (showSubtitle)
                Expanded(
                  child: Text(
                    subtitle!,
                    style: EText.caption.copyWith(
                      color: accent.withValues(alpha: 0.62),
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                )
              else
                const Spacer(),
              if (showChip) ...[
                if (showSubtitle) const SizedBox(width: ELayout.spaceSm),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: EStatusChip(label: chipLabel!, tone: chipTone!),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _compactBody() {
    final showSubtitle = subtitle != null && subtitle!.isNotEmpty;
    final labelColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: _compactTitleStyle.copyWith(color: accent),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),
        if (showSubtitle) ...[
          const SizedBox(height: ELayout.spaceXs),
          Text(
            subtitle!,
            style: _compactSubtitleStyle.copyWith(
              color: accent.withValues(alpha: 0.62),
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ],
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Expanded requires a bounded max width; callers sometimes pass
        // unbounded (e.g. Wrap / loose parents).
        final bool bounded = constraints.maxWidth.isFinite;
        final bool showLabel =
            !bounded || constraints.maxWidth >= 16 + ELayout.spaceSm + 20;
        if (!showLabel) {
          return Tooltip(
            message: title,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Icon(icon, size: 16, color: accent),
            ),
          );
        }
        return Row(
          mainAxisSize: bounded ? MainAxisSize.max : MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: accent),
            const SizedBox(width: ELayout.spaceSm),
            if (bounded) Expanded(child: labelColumn) else labelColumn,
            if (trailing != null) ...[
              const SizedBox(width: ELayout.spaceXs),
              trailing!,
            ],
          ],
        );
      },
    );
  }
}
