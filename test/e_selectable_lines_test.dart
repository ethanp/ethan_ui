import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late String? clipboardText;

  setUp(() {
    clipboardText = null;
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            clipboardText =
                (methodCall.arguments as Map<Object?, Object?>)['text']
                    as String?;
          }
          return null;
        });
  });

  testWidgets('copying selected lines keeps a line break between them', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ESelectableLines(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('@@ -1,2 +1,2 @@'),
                Text('-old line'),
                Text('+new line'),
                Text(' unchanged line'),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('+new line'));
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();

    expect(
      clipboardText,
      '@@ -1,2 +1,2 @@\n-old line\n+new line\n unchanged line',
    );
  });
}
