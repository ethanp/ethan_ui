import 'package:flutter/widgets.dart';

/// Actions that every [EAppHeader] under this shows after its own, so that what
/// belongs to the whole app sits in the same corner of every screen.
class const EAppWideHeaderActions({
  super.key,
  required final List<Widget> actions,
  required super.child,
}) extends InheritedWidget {
  static List<Widget> of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<EAppWideHeaderActions>()
          ?.actions ??
      const [];

  @override
  bool updateShouldNotify(EAppWideHeaderActions oldWidget) =>
      actions != oldWidget.actions;
}
