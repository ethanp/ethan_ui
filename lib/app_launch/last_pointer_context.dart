import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// What the user last pointed at, so an error thrown from a gesture (a
/// double-click that selects a word, a tap handler) can say which widgets
/// were under the pointer. The Flutter stack of such an error is all
/// framework frames and names no screen.
class LastPointerContext() {
  /// A gesture error is thrown during the pointer event itself or just after
  /// it; anything later is not attributed to the pointer.
  static const _attributionWindow = Duration(seconds: 1);

  static const _nearestWidgetCount = 10;

  static final _screenLikeName = RegExp(r'(Screen|Page|Sheet|Dialog)$');

  PointerEvent? _lastEvent;
  final Stopwatch _sinceLastEvent = Stopwatch();

  /// Starts tracking. Call once after the widgets binding is initialized.
  void startTracking() {
    GestureBinding.instance.pointerRouter.addGlobalRoute((event) {
      if (event is! PointerDownEvent && event is! PointerUpEvent) return;
      _lastEvent = event;
      _sinceLastEvent
        ..reset()
        ..start();
    });
  }

  /// `pointer: down at (412, 230) over TextSpan ← Text ← ... ; screen:
  /// HistoryScreen`, or null when no pointer event just happened or nothing
  /// built by a widget sits under it.
  String? get describeIfJustPointed {
    final PointerEvent? event = _lastEvent;
    if (event == null || _sinceLastEvent.elapsed > _attributionWindow) {
      return null;
    }
    final List<String> widgetNames = _widgetNamesUnder(event);
    if (widgetNames.isEmpty) return null;
    final String kind = event is PointerDownEvent ? 'down' : 'up';
    final String? screenName = widgetNames
        .where(_screenLikeName.hasMatch)
        .firstOrNull;
    return [
      '  pointer: $kind at (${event.position.dx.round()}, '
          '${event.position.dy.round()}) over '
          '${widgetNames.take(_nearestWidgetCount).join(' ← ')}',
      if (screenName != null) '  screen: $screenName',
    ].join('\n');
  }

  /// Widget names from the hit render object outward to the root.
  List<String> _widgetNamesUnder(PointerEvent event) {
    final HitTestResult hitTestResult = HitTestResult();
    WidgetsBinding.instance.hitTestInView(
      hitTestResult,
      event.position,
      event.viewId,
    );
    for (final HitTestEntry entry in hitTestResult.path) {
      final Object target = entry.target;
      if (target is! RenderObject) continue;
      final Object? creator = target.debugCreator;
      if (creator is! DebugCreator) continue;
      final List<String> widgetNames = [
        creator.element.widget.runtimeType.toString(),
      ];
      creator.element.visitAncestorElements((ancestor) {
        widgetNames.add(ancestor.widget.runtimeType.toString());
        return true;
      });
      return widgetNames;
    }
    return const [];
  }
}
