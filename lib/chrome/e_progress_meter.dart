import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_text.dart';
import 'e_status_chip.dart';

/// How far through a thing: [leadingLabel] names what the track measures.
///
/// Not a nested card — sit this on the parent surface with type and spacing.
class const EProgressMeter({
  required final double value,
  required final String leadingLabel,
  final String? trailingLabel,
  final EStatusTone tone = EStatusTone.success,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _labels(),
        const SizedBox(height: 4),
        _track(),
      ],
    );
  }

  Widget _labels() {
    return Row(
      children: [
        Text(
          leadingLabel,
          style: EText.caption.copyWith(
            color: tone.foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (trailingLabel != null) ...[
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              trailingLabel!,
              style: EText.caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ],
    );
  }

  Widget _track() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: 5,
        backgroundColor: EColors.surfaceRaised,
        valueColor: AlwaysStoppedAnimation<Color>(tone.foreground),
      ),
    );
  }
}
