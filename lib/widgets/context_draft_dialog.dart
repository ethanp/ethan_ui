import 'package:material_ui/material_ui.dart';

extension ContextDraftDialog on BuildContext {
  /// A dialog holding something the user is writing or drawing: a click or tap
  /// outside leaves it open, so a stray one loses nothing, while Esc closes it.
  ///
  /// Where closing has to wait, as while sending, wrap the dialog in a
  /// [PopScope] with `canPop: false`, which holds Esc off.
  ///
  /// A dialog with nothing to lose uses [showDialog], which Esc and an outside
  /// click both close. Its `barrierDismissible: false` turns both off.
  Future<T?> showDraftDialog<T>({
    required WidgetBuilder builder,
    bool useSafeArea = true,
  }) {
    final NavigatorState navigator = Navigator.of(this, rootNavigator: true);
    return navigator.push(
      _DraftDialogRoute<T>(
        context: this,
        builder: builder,
        themes: InheritedTheme.capture(from: this, to: navigator.context),
        barrierColor:
            DialogTheme.of(this).barrierColor ??
            Theme.of(this).dialogTheme.barrierColor ??
            Colors.black54,
        useSafeArea: useSafeArea,
        traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
      ),
    );
  }
}

class _DraftDialogRoute<T>({
  required super.context,
  required super.builder,
  super.themes,
  super.barrierColor,
  super.useSafeArea,
  super.traversalEdgeBehavior,
}) extends DialogRoute<T> {
  // Flutter closes a route on Esc only if its barrier is dismissible, so the
  // route stays dismissible and the barrier is kept from hearing the pointer.
  @override
  Widget buildModalBarrier() => AbsorbPointer(child: super.buildModalBarrier());
}
