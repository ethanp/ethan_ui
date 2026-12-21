import 'package:ethan_ui/app_launch/flutter_error_report.dart';
import 'package:ethan_ui/app_launch/last_pointer_context.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _HistoryScreen extends StatelessWidget {
  const _HistoryScreen();

  @override
  Widget build(BuildContext context) =>
      const Center(child: Text('chart', textDirection: TextDirection.ltr));
}

void main() {
  testWidgets('a click names the screen and widgets under the pointer', (
    tester,
  ) async {
    final LastPointerContext pointerContext = LastPointerContext()
      ..startTracking();
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: _HistoryScreen(),
      ),
    );

    await tester.tap(find.text('chart'));

    final String? description = pointerContext.describeIfJustPointed;
    expect(description, contains('pointer: up at'));
    expect(description, contains('RichText'));
    expect(description, contains('screen: _HistoryScreen'));
  });

  test('an error with only SDK frames still names its top frames', () {
    final FlutterErrorDetails details = FlutterErrorDetails(
      exception: StateError('boom'),
      stack: StackTrace.fromString(
        '#0 StaticSelectionContainerDelegate.handleSelectWord '
        '(package:flutter/src/widgets/selectable_region.dart:2265)\n',
      ),
    );

    final String report = FlutterErrorReport(
      details,
      pointerContext: '  pointer: down at (1, 2) over Text',
    ).text;

    expect(report, contains('at: StaticSelectionContainerDelegate'));
    expect(report, endsWith('pointer: down at (1, 2) over Text'));
  });
}
