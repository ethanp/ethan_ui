import 'package:material_ui/material_ui.dart';

import '../theme/e_layout.dart';
import '../theme/e_text.dart';

class const ESectionHeader({
  super.key,
  required final String title,
  final String? subtitle,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(ELayout.spaceLg),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: EText.headline.small),
                if (subtitle != null) ...[
                  const SizedBox(height: ELayout.spaceXs),
                  Text(subtitle!, style: EText.body.small),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
