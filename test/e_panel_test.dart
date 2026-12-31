import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpPanel(WidgetTester tester, Widget panel) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(child: SizedBox(width: 300, child: panel)),
          ),
        ),
      );

  testWidgets('title and status share the top line, above the body', (
    tester,
  ) async {
    var tapped = false;
    await pumpPanel(
      tester,
      EPanel(
        title: 'A title long enough to wrap beside its status',
        status: TextButton(
          onPressed: () => tapped = true,
          child: const Text('Add'),
        ),
        child: const Text('Body'),
      ),
    );

    final Rect panel = tester.getRect(find.byType(EPanel));
    final Rect title = tester.getRect(find.textContaining('A TITLE'));
    final Rect status = tester.getRect(find.byType(TextButton));
    final Rect body = tester.getRect(find.text('Body'));
    expect(title.right, lessThan(status.left));
    expect(status.right, lessThan(panel.right));
    expect(title.center.dy, moreOrLessEquals(status.center.dy, epsilon: 0.5));
    expect(body.top, greaterThan(title.bottom));
    expect(body.bottom, lessThan(panel.bottom));

    await tester.tap(find.text('Add'));
    expect(tapped, isTrue);
  });

  testWidgets('sizes itself inside an equal-height row', (tester) async {
    await pumpPanel(
      tester,
      const IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: EPanel(title: 'Short', child: Text('One')),
            ),
            Expanded(
              child: EPanel(title: 'Tall', child: SizedBox(height: 90)),
            ),
          ],
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final Iterable<double> heights = tester
        .renderObjectList<RenderBox>(find.byType(EPanel))
        .map((panel) => panel.size.height);
    expect(heights.toSet(), hasLength(1));
    expect(heights.first, greaterThan(90));
  });
}
