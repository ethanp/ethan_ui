import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'copying a multi-line selection keeps each line on its own line',
    (tester) async {
      String? clipboardText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            clipboardText =
                (methodCall.arguments as Map<Object?, Object?>)['text']
                    as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: LogTextView(
              log:
                  '[18:32:17.56|WARN|Watch] refresh failed\n'
                  '  error: connection reset\n'
                  '\n'
                  '  #0 Watch.refresh (package:app/watch.dart:143:19)',
              textStyle: TextStyle(fontSize: 12),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('refresh failed'));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.meta);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.meta);
      await tester.pumpAndSettle();

      expect(
        clipboardText,
        '[18:32:17.56|WARN|Watch] refresh failed\n'
        '  error: connection reset\n'
        '\n'
        '  #0 Watch.refresh (package:app/watch.dart:143:19)',
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets('clearing a scrolled log does not leave a scrollbar behind', (
    tester,
  ) async {
    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);
    final log = [for (var index = 0; index < 80; index++) 'line $index']
        .join('\n');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 200,
            child: LogTextView(
              log: log,
              controller: scrollController,
              textStyle: const TextStyle(fontSize: 12),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    scrollController.jumpTo(scrollController.position.maxScrollExtent);
    await tester.pump();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 200,
            child: LogTextView(
              log: '',
              controller: scrollController,
              textStyle: const TextStyle(fontSize: 12),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('(no log yet)'), findsOneWidget);
    expect(find.byType(Scrollbar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'following a growing log draws nothing once the new lines are on screen',
    (tester) async {
      Future<void> showLines(int lineCount) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 200,
              child: LogTextView(
                log: [
                  for (var index = 0; index < lineCount; index++) 'line $index',
                ].join('\n'),
                textStyle: const TextStyle(fontSize: 12),
              ),
            ),
          ),
        ),
      );
      await showLines(80);
      await tester.pumpAndSettle();

      await showLines(120);
      await tester.pump();
      await tester.pump();
      // Past a scrollbar's wait before it fades, and into the fade.
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.textContaining('line 119'), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.binding.transientCallbackCount, 0);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );
}
