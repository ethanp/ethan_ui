import 'package:material_ui/material_ui.dart';

import '../theme/e_layout.dart';
import '../theme/e_text.dart';
import 'e_readable_measure.dart';

/// A card's title, with an optional [trailing] control beside it and an
/// optional [blurb] (what the card shows, how to read it) beneath, held to a
/// readable measure however wide the card is.
class const ECardHeader({
  super.key,
  required final String title,
  final String? blurb,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final Widget titleText = Text(title, style: EText.cardTitle);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: ELayout.spaceXs,
      children: [
        if (trailing == null)
          titleText
        else
          Row(
            children: [
              Expanded(child: titleText),
              trailing!,
            ],
          ),
        if (blurb != null)
          EReadableMeasure(child: Text(blurb!, style: EText.caption)),
      ],
    );
  }
}
