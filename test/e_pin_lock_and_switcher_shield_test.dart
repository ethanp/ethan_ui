import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('content is covered under the PIN pad and the switcher cover', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: EPinLockAndSwitcherShield(
          pin: '1234',
          child: Builder(
            builder: (context) => Text(
              EPinLockAndSwitcherShield.isCoveringContentOf(context)
                  ? 'covered'
                  : 'uncovered',
            ),
          ),
        ),
      ),
    );
    Future<void> enterPin() async {
      for (final digit in ['1', '2', '3', '4']) {
        await tester.tap(find.text(digit));
      }
      await tester.pumpAndSettle();
    }

    expect(find.text('covered'), findsOneWidget);
    await enterPin();
    expect(find.text('uncovered'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('covered'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('covered'), findsOneWidget);
    await enterPin();
    expect(find.text('uncovered'), findsOneWidget);
  });
}
