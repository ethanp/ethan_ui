import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> openDraft(WidgetTester tester, {required bool canClose}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => context.showDraftDialog<void>(
              builder: (_) => PopScope(
                canPop: canClose,
                child: const Dialog(child: TextField(autofocus: true)),
              ),
            ),
            child: const Text('Write'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Write'));
    await tester.pumpAndSettle();
  }

  Future<void> pressEsc(WidgetTester tester) async {
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
  }

  testWidgets('a draft outlasts a click outside and closes on Esc', (
    tester,
  ) async {
    await openDraft(tester, canClose: true);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);

    await pressEsc(tester);
    expect(find.byType(Dialog), findsNothing);
  }, variant: TargetPlatformVariant.desktop());

  testWidgets('a draft that cannot close yet stays on Esc', (tester) async {
    await openDraft(tester, canClose: false);
    await pressEsc(tester);
    expect(find.byType(Dialog), findsOneWidget);
  });
}
