import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_layout.dart';
import '../theme/e_text.dart';
import 'e_readable_measure.dart';

/// Rows of a label and the control that sets it: switches, sliders, date
/// buttons. Each row reads label-then-value on one line, with switches and
/// small controls at the right edge and sliders full width beneath, so the
/// table works as well in a narrow side pane as on a phone. The table keeps
/// to [maxWidth] at the left, so a wide window does not push controls to its
/// far edge.
class const ELabeledControlTable({
  super.key,
  required final List<ELabeledControlSection> sections,
  final double maxWidth = 560,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return EReadableMeasure(
      maxWidth: maxWidth * ELayout.typeScale,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: ELayout.spaceMd,
        children: sections,
      ),
    );
  }
}

/// A run of rows in an [ELabeledControlTable], under an optional small
/// [title] so a long table scans as groups.
class const ELabeledControlSection({
  final String? title,
  required final List<ELabeledControlRow> rows,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(bottom: ELayout.spaceXs),
            child: Text(
              title!.toUpperCase(),
              style: EText.label.small.copyWith(
                color: EColors.textMuted,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ...rows,
      ],
    );
  }
}

/// One row of an [ELabeledControlTable]: label (with an optional [caption]
/// beneath it), and the control. Build one with [slider], [toggle], or
/// [trailing].
class const ELabeledControlRow._({
  required final String label,
  final Widget? caption,
  final Widget? endControl,
  final Widget? fullWidthControl,
  final String? valueText,
  final Widget? below,
}) extends StatelessWidget {
  static TextStyle get labelStyle => EText.caption;

  /// For a [caption]: small, muted text under the label.
  static TextStyle get captionStyle => EText.body.tiny.tertiary;

  /// Label and value on one line, the slider full width beneath, and
  /// [below] (e.g. a line tracing what the slider changes) under that.
  factory slider({
    required String label,
    Widget? caption,
    required Widget slider,
    String? valueText,
    Widget? valueControl,
    Widget? below,
  }) => ELabeledControlRow._(
    label: label,
    caption: caption,
    endControl: valueControl,
    fullWidthControl: slider,
    valueText: valueText,
    below: below,
  );

  /// A switch at the end of the label's line.
  factory toggle({
    required String label,
    Widget? caption,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => ELabeledControlRow._(
    label: label,
    caption: caption,
    endControl: Switch(value: value, onChanged: onChanged),
  );

  /// Any small control (a date button, a segmented control) at the end of
  /// the label's line.
  factory trailing({
    required String label,
    Widget? caption,
    required Widget child,
  }) => ELabeledControlRow._(label: label, caption: caption, endControl: child);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ELayout.spaceXs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [_labelLine(), ?fullWidthControl, ?below],
      ),
    );
  }

  Widget _labelLine() {
    return Row(
      spacing: ELayout.spaceMd,
      children: [
        Expanded(child: _labelWithCaption()),
        if (valueText != null) _value(),
        ?endControl,
      ],
    );
  }

  Widget _labelWithCaption() {
    final Widget labelText = Text(label, style: labelStyle);
    if (caption == null) return labelText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        labelText,
        DefaultTextStyle.merge(style: captionStyle, child: caption!),
      ],
    );
  }

  Widget _value() {
    return Text(
      valueText!,
      textAlign: TextAlign.right,
      style: EText.caption.copyWith(
        color: EColors.textPrimary,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
