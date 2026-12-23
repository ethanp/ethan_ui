import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../chrome/e_tab_bar.dart';

/// Scrolls the on-screen vertical page to its end and fails if any of its text
/// is still under the [ETabBar]. Needs no knowledge of what the page holds.
/// The screen needs a top and bottom inset for this to mean anything, so apply
/// a phone [EScreenFixture] first.
Future<void> expectPageEndClearsBottomBar(WidgetTester tester) async {
  final Finder page = find
      .byWidgetPredicate(
        (widget) =>
            widget is Scrollable &&
            axisDirectionToAxis(widget.axisDirection) == Axis.vertical,
      )
      .hitTestable()
      .first;
  final ScrollPosition position = tester.state<ScrollableState>(page).position;
  // Lazy lists only learn their real length as they build further down.
  double reached = -1;
  while (position.maxScrollExtent > reached) {
    reached = position.maxScrollExtent;
    position.jumpTo(reached);
    await tester.pumpAndSettle();
  }
  final Finder texts = find.descendant(
    of: page,
    matching: find.byType(RichText),
  );
  expect(texts, findsWidgets);
  final double lowestText = texts
      .evaluate()
      .map((element) => _visibleBottom(element.renderObject! as RenderBox))
      .reduce((lower, other) => lower > other ? lower : other);
  expect(
    lowestText,
    lessThanOrEqualTo(tester.getTopLeft(find.byType(ETabBar)).dy),
  );
}

/// Where [text] stops being painted: its own bottom, or that of a nested
/// scroll window which clips it.
double _visibleBottom(RenderBox text) {
  double bottom = text.localToGlobal(Offset(0, text.size.height)).dy;
  for (
    RenderObject? ancestor = text.parent;
    ancestor != null;
    ancestor = ancestor.parent
  ) {
    if (ancestor is RenderAbstractViewport && ancestor is RenderBox) {
      final viewport = ancestor as RenderBox;
      bottom = math.min(
        bottom,
        viewport.localToGlobal(Offset(0, viewport.size.height)).dy,
      );
    }
  }
  return bottom;
}
