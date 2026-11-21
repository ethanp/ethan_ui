import 'package:material_ui/material_ui.dart';

import '../theme/e_layout.dart';

/// How much room a window or region has, in phone points (width divided by
/// [ELayout.typeScale], so a macOS window is judged by what fits at its
/// larger type). One vocabulary for "phone-sized", "room for a side pane",
/// and "room for everything", instead of per-screen pixel checks.
enum EWidthClass({required final double minPhoneWidth}) {
  /// A phone, or a window narrow enough to lay out like one.
  compact(minPhoneWidth: 0),

  /// Room for a side pane or two columns.
  medium(minPhoneWidth: 600),

  /// Room for several columns and a side pane together.
  wide(minPhoneWidth: 1100);

  static EWidthClass forWidth(double width) {
    final double phoneWidth = width / ELayout.typeScale;
    return values.lastWhere(
      (widthClass) => phoneWidth >= widthClass.minPhoneWidth,
    );
  }

  /// The window's class.
  static EWidthClass of(BuildContext context) =>
      forWidth(MediaQuery.sizeOf(context).width);

  bool get isCompact => this == compact;
}
