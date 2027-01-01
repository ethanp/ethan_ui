import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a hidden tab draws no frames', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ETheme.material3Dark,
        home: const EMainTabScreen(
          tabs: [
            EMainTab(
              icon: Icons.hourglass_empty,
              label: 'Loading',
              screen: Center(child: CircularProgressIndicator()),
            ),
            EMainTab(
              icon: Icons.check,
              label: 'Still',
              screen: Text('nothing moves here'),
            ),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.transientCallbackCount, isPositive);

    await tester.tap(find.text('Still'));
    await tester.pumpAndSettle();

    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('returnToFirstTab shows the first tab at its root', (
    tester,
  ) async {
    final returnToFirstTab = ValueNotifier<int>(0);
    addTearDown(returnToFirstTab.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: ETheme.material3Dark,
        home: EMainTabScreen(
          returnToFirstTab: returnToFirstTab,
          tabs: [
            EMainTab(
              icon: Icons.notes,
              label: 'Notes',
              screen: Builder(
                builder: (context) => TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const Text('pushed on Notes'),
                    ),
                  ),
                  child: const Text('notes root'),
                ),
              ),
            ),
            const EMainTab(
              icon: Icons.bar_chart,
              label: 'Trends',
              screen: Text('trends root'),
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('notes root'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trends'));
    await tester.pumpAndSettle();

    returnToFirstTab.value++;
    await tester.pumpAndSettle();

    expect(find.text('notes root'), findsOneWidget);
    expect(find.text('pushed on Notes'), findsNothing);
    expect(find.text('trends root'), findsNothing);
  });
}
