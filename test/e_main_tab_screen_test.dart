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
}
