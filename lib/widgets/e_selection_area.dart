import 'package:material_ui/material_ui.dart';

/// A [SelectionArea] that text fields can live inside. Use it instead of
/// [SelectionArea] everywhere.
///
/// Under a plain one, up and down in any text field throw and the caret stays
/// put (Flutter 3.50.1): the field's vertical caret action is typed for every
/// caret movement, while the area's override of it casts that action to the
/// line movement alone. An override typed like the field's, nearer than the
/// area's, avoids the cast.
class const ESelectionArea({
  super.key,
  final FocusNode? focusNode,
  final Widget Function(BuildContext, SelectableRegionState)
      contextMenuBuilder =
      _platformContextMenu,
  required final Widget child,
}) extends StatelessWidget {
  static Widget _platformContextMenu(
    BuildContext context,
    SelectableRegionState selectableRegionState,
  ) => AdaptiveTextSelectionToolbar.selectableRegion(
    selectableRegionState: selectableRegionState,
  );

  @override
  Widget build(BuildContext context) => SelectionArea(
    focusNode: focusNode,
    contextMenuBuilder: contextMenuBuilder,
    child: Builder(
      builder: (areaContext) => Actions(
        actions: {
          ExtendSelectionVerticallyToAdjacentLineIntent:
              _LineCaretMovementInsideSelectionArea(areaContext),
        },
        child: child,
      ),
    ),
  );
}

/// Stands where the area's own line movement action would be looked up, and
/// hands on to whoever the movement is meant for: the text field that asked
/// ([callingAction]), or, when focus is on something else in the area, the
/// area itself, so Shift+Up and Shift+Down still extend its selection.
class _LineCaretMovementInsideSelectionArea(
  /// Above this action, so a lookup from it finds the area's.
  final BuildContext _areaContext,
) extends ContextAction<DirectionalCaretMovementIntent> {
  Action<Intent>? _target(Intent intent) =>
      callingAction ?? Actions.maybeFind<Intent>(_areaContext, intent: intent);

  @override
  bool isEnabled(
    DirectionalCaretMovementIntent intent, [
    BuildContext? context,
  ]) => switch (_target(intent)) {
    null => false,
    final ContextAction<Intent> target => target.isEnabled(intent, context),
    final Action<Intent> target => target.isEnabled(intent),
  };

  @override
  bool consumesKey(DirectionalCaretMovementIntent intent) =>
      _target(intent)?.consumesKey(intent) ?? false;

  @override
  Object? invoke(
    DirectionalCaretMovementIntent intent, [
    BuildContext? context,
  ]) => switch (_target(intent)) {
    null => null,
    final ContextAction<Intent> target => target.invoke(intent, context),
    final Action<Intent> target => target.invoke(intent),
  };
}
