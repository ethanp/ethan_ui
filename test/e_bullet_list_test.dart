import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('bullet text spans the full width a sibling paragraph gets', (
    tester,
  ) async {
    const String sentence =
        'one two three four five six seven eight nine ten eleven twelve ';
    final String longPoint = sentence * 6;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 700,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  EBulletList(bullets: [longPoint]),
                  Text(longPoint, key: const Key('sibling')),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final double bulletTextWidth = tester
        .getSize(find.text(longPoint).first)
        .width;
    final double bulletGutter = tester.getSize(find.text('•')).width;
    expect(bulletTextWidth, greaterThan(ELayout.feedContentMaxWidth));
    expect(bulletTextWidth + bulletGutter + ELayout.spaceSm, closeTo(700, 0.5));
  });

  testWidgets(
    'text in an ECard is selectable while buttons and sliders still work',
    (tester) async {
      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map)['text'] as String?;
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
      int buttonTaps = 0;
      double sliderValue = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ECard(
              child: StatefulBuilder(
                builder: (context, setState) => Column(
                  children: [
                    const Text('Explanatory caption'),
                    const EBulletList(bullets: ['first point']),
                    TextButton(
                      onPressed: () => buttonTaps++,
                      child: const Text('Recalculate'),
                    ),
                    Slider(
                      value: sliderValue,
                      onChanged: (value) => setState(() => sliderValue = value),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(SelectionArea), findsOneWidget);

      await tester.tap(find.text('Recalculate'));
      expect(buttonTaps, 1);

      await tester.drag(find.byType(Slider), const Offset(200, 0));
      expect(sliderValue, greaterThan(0));

      final TestGesture selectionDrag = await tester.startGesture(
        tester.getTopLeft(find.text('Explanatory caption')) +
            const Offset(1, 5),
        kind: PointerDeviceKind.mouse,
      );
      await selectionDrag.moveTo(
        tester.getTopRight(find.text('Explanatory caption')) +
            const Offset(-1, 5),
      );
      await selectionDrag.up();
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(copiedText, contains('Explanatory'));
    },
  );

  testWidgets('bullet list outside a SelectionArea provides its own', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: EBulletList(bullets: ['alone'])),
      ),
    );
    expect(find.byType(SelectionArea), findsOneWidget);
  });

  testWidgets('a drag inside one side-by-side card never selects the other', (
    tester,
  ) async {
    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map)['text'] as String?;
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
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ECard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('left first'),
                      SizedBox(height: 20),
                      Text('left second'),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ECard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('right first'),
                      SizedBox(height: 20),
                      Text('right second'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final TestGesture selectionDrag = await tester.startGesture(
      tester.getTopLeft(find.text('left first')) + const Offset(1, 5),
      kind: PointerDeviceKind.mouse,
    );
    await selectionDrag.moveTo(
      tester.getBottomRight(find.text('right second')) + const Offset(-1, -5),
    );
    await selectionDrag.up();
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);

    expect(copiedText, contains('left'));
    expect(copiedText, isNot(contains('right')));
  });

  testWidgets('a drag inside one ESplitPanes column never selects the other', (
    tester,
  ) async {
    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map)['text'] as String?;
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
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ESplitPanes(
            kind: ESplitPanesKind.columns,
            breakpoint: 600,
            initialSizedWidth: 500,
            left: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('left first'),
                SizedBox(height: 20),
                Text('left second'),
              ],
            ),
            right: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('right first'),
                SizedBox(height: 20),
                Text('right second'),
              ],
            ),
          ),
        ),
      ),
    );

    final TestGesture selectionDrag = await tester.startGesture(
      tester.getTopLeft(find.text('left first')) + const Offset(1, 5),
      kind: PointerDeviceKind.mouse,
    );
    await selectionDrag.moveTo(
      tester.getBottomRight(find.text('right second')) + const Offset(-1, -5),
    );
    await selectionDrag.up();
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);

    expect(copiedText, contains('left'));
    expect(copiedText, isNot(contains('right')));
  });
}
