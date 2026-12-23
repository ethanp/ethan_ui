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

    errorBus.add(AppError('Save goal', 'disk full', null));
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

    errorBus.add(AppError('Test', 'Layout loop', null));
    await tester.pump();
    await tester.tap(find.text('Dismiss'));
    await tester.pump();
    expect(find.text('Test: Layout loop'), findsNothing);

    errorBus.add(AppError('Test', 'Layout loop', null));
    await tester.pump();
    expect(find.text('Test: Layout loop'), findsNothing);

    errorBus.add(AppError('Test', 'A different failure', null));
    await tester.pumpAndSettle();
    expect(find.text('Test: A different failure'), findsOneWidget);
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
      errorBus.add(AppError('Test', 'First failure', null));
      errorBus.add(AppError('Test', 'Second failure', null));
      await tester.pumpAndSettle();
      expect(find.text('Test: First failure'), findsOneWidget);
      expect(find.text('Test: Second failure'), findsNothing);
      expect(find.text('+1 more'), findsOneWidget);
    }

    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();
    expect(find.text('Test: Second failure'), findsOneWidget);
    expect(find.text('+1 more'), findsNothing);
  });
}
