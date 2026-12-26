import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_layout.dart';
import '../theme/e_text.dart';
import 'e_status_chip.dart';

/// One step something passes through, such as `Sent`.
class const EMilestone({
  required final String label,

  /// Null until it is reached.
  required final DateTime? reachedAt,
  final EStatusTone tone = EStatusTone.accent,
});

/// The steps something passes through, left to right on one line, each with
/// the clock time and day it was reached. A step not reached yet keeps its
/// place, dimmed, so the strip does not move as steps are reached.
class const EMilestoneStrip({
  super.key,
  required final List<EMilestone> milestones,
}) extends StatelessWidget {
  static const _dotSize = 8.0;

  /// Keeps the steps together on a wide screen.
  static double get _stepMaxWidth => ELayout.typeSize(112);

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: _stepMaxWidth * milestones.length),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, milestone) in milestones.indexed)
          Expanded(
            child: _step(
              milestone,
              next: milestones.elementAtOrNull(index + 1),
            ),
          ),
      ],
    ),
  );

  Widget _step(EMilestone milestone, {required EMilestone? next}) {
    final DateTime? reachedAt = milestone.reachedAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _dot(milestone),
            if (next != null)
              Expanded(
                child: Container(
                  height: 1.5,
                  margin: const EdgeInsets.symmetric(
                    horizontal: ELayout.spaceXs,
                  ),
                  color: next.reachedAt == null
                      ? EColors.border
                      : next.tone.foreground.withValues(alpha: 0.5),
                ),
              ),
          ],
        ),
        ELayout.vSpace.xs,
        _line(
          milestone.label,
          EText.label.small.copyWith(
            color: reachedAt == null
                ? EColors.textMuted
                : milestone.tone.foreground,
            height: 1.3,
          ),
        ),
        _line(
          reachedAt?.clockTime() ?? '–',
          EText.label.medium.copyWith(
            color: reachedAt == null ? EColors.textMuted : null,
            height: 1.3,
          ),
        ),
        if (reachedAt != null)
          _line(
            reachedAt.relativeDayOrDate,
            EText.label.small.copyWith(
              color: EColors.textMuted,
              fontWeight: FontWeight.w400,
              height: 1.3,
            ),
          ),
      ],
    );
  }

  Widget _dot(EMilestone milestone) => Container(
    width: _dotSize,
    height: _dotSize,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: milestone.reachedAt == null ? null : milestone.tone.foreground,
      border: Border.all(
        color: milestone.reachedAt == null
            ? EColors.borderStrong
            : milestone.tone.foreground,
        width: 1.5,
      ),
    ),
  );

  /// A long date shrinks to its step rather than being cut off.
  Widget _line(String text, TextStyle style) => Padding(
    padding: const EdgeInsets.only(right: ELayout.spaceXs),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(text, maxLines: 1, style: style),
    ),
  );
}
