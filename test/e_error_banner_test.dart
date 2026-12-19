import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('error bus message stays visible above pushed routes', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        builder: (context, child) =>
            EErrorBanner(emailSubject: 'Test error', child: child!),
        home: const Scaffold(body: Text('home')),
      ),
    );

    errorBus.add('Save goal: disk full');
    await tester.pump();
    expect(find.text('Save goal: disk full'), findsOneWidget);

    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('detail')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('detail'), findsOneWidget);
    expect(find.text('Save goal: disk full'), findsOneWidget);
  });

  testWidgets('a dismissed error stays dismissed when it repeats', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) =>
            EErrorBanner(emailSubject: 'Test error', child: child!),
        home: const Scaffold(body: Text('home')),
      ),
    );

    errorBus.add('Layout loop');
    await tester.pump();
    await tester.tap(find.text('Dismiss'));
    await tester.pump();
    expect(find.text('Layout loop'), findsNothing);

    errorBus.add('Layout loop');
    await tester.pump();
    expect(find.text('Layout loop'), findsNothing);

    errorBus.add('A different failure');
    await tester.pumpAndSettle();
    expect(find.text('A different failure'), findsOneWidget);
  });

  testWidgets('two alternating errors do not swap the toast', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) =>
            EErrorBanner(emailSubject: 'Test error', child: child!),
        home: const Scaffold(body: Text('home')),
      ),
    );

    for (var round = 0; round < 3; round++) {
      errorBus.add('First failure');
      errorBus.add('Second failure');
      await tester.pumpAndSettle();
      expect(find.text('First failure'), findsOneWidget);
      expect(find.text('Second failure'), findsNothing);
      expect(find.text('+1 more'), findsOneWidget);
    }

    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();
    expect(find.text('Second failure'), findsOneWidget);
    expect(find.text('+1 more'), findsNothing);
  });
}
