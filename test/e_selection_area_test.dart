import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<TextEditingController> pumpFieldInSelectionArea(
    WidgetTester tester,
  ) async {
    final controller = TextEditingController(text: 'one\ntwo\nsix');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ESelectionArea(
            child: TextField(
              controller: controller,
              autofocus: true,
              maxLines: 3,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    controller.selection = const TextSelection.collapsed(offset: 5);
    await tester.pump();
    return controller;
  }

  for (final (selector, expected) in const [
    ('moveUp:', TextSelection.collapsed(offset: 1)),
    ('moveDown:', TextSelection.collapsed(offset: 9)),
    (
      'moveUpAndModifySelection:',
      TextSelection(baseOffset: 5, extentOffset: 1),
    ),
    (
      'moveDownAndModifySelection:',
      TextSelection(baseOffset: 5, extentOffset: 9),
    ),
  ]) {
    testWidgets('$selector moves the caret of a field in the area', (
      tester,
    ) async {
      final controller = await pumpFieldInSelectionArea(tester);

      tester
          .state<EditableTextState>(find.byType(EditableText))
          .performSelector(selector);
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(controller.selection.baseOffset, expected.baseOffset);
      expect(controller.selection.extentOffset, expected.extentOffset);
    });
  }

  testWidgets('arrow keys move the caret of a field in the area', (
    tester,
  ) async {
    final controller = await pumpFieldInSelectionArea(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(controller.selection.extentOffset, 1);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(controller.selection.extentOffset, 9);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets(
    'Shift+Down extends the text selection while a button in the area has focus',
    (tester) async {
      final buttonFocus = FocusNode();
      addTearDown(buttonFocus.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ESelectionArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('first line'),
                  const Text('second line'),
                  TextButton(
                    focusNode: buttonFocus,
                    onPressed: () {},
                    child: const Text('button'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      List<TextSelection> selectionsIn(String line) => tester
          .renderObject<RenderParagraph>(
            find.descendant(
              of: find.text(line),
              matching: find.byType(RichText),
            ),
          )
          .selections;

      final firstLine = tester.getRect(find.text('first line'));
      final drag = await tester.startGesture(
        firstLine.centerLeft,
        kind: PointerDeviceKind.mouse,
      );
      await drag.moveTo(firstLine.center);
      await drag.up();
      await tester.pump();
      buttonFocus.requestFocus();
      await tester.pump();
      expect(selectionsIn('first line'), isNotEmpty);
      expect(selectionsIn('second line'), isEmpty);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(selectionsIn('second line'), isNotEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );
}
