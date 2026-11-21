import 'package:flutter/material.dart';

import '../theme/e_layout.dart';

/// Holds prose (or a label → value table) to a comfortable line length and
/// sits it at the left, so a wide window does not stretch one line of text,
/// or a label and its value, across the whole screen. Given loose width (a
/// [Wrap]), it is only as wide as its child, so measures can sit side by side.
class const EReadableMeasure({
  super.key,
  required final Widget child,
  final double maxWidth = ELayout.feedContentMaxWidth,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      widthFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
