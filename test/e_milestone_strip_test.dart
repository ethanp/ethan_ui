import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> showStrip(
    WidgetTester tester, {
    required double width,
    DateTime? resolvedAt,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: EMilestoneStrip(
              milestones: [
                EMilestone(
                  label: 'Sent',
                  reachedAt: DateTime(2024, 9, 25, 22, 41),
                ),
                EMilestone(label: 'Resolved', reachedAt: resolvedAt),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('a step keeps its place when it is reached', (tester) async {
    await showStrip(tester, width: 300);
    final Offset unreached = tester.getTopLeft(find.text('Resolved'));
    expect(find.text('10:41 PM'), findsOneWidget);
    expect(find.text('–'), findsOneWidget);

    await showStrip(
      tester,
      width: 300,
      resolvedAt: DateTime(2024, 9, 26, 9, 5),
    );
    expect(tester.getTopLeft(find.text('Resolved')), unreached);
    expect(find.text('9:05 AM'), findsOneWidget);
    expect(find.textContaining('ago'), findsNothing);
  });

  testWidgets('a long date fits a narrow strip', (tester) async {
    await showStrip(tester, width: 120);
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.text('September 25, 2024')).right, lessThan(60));
  });
}
