import 'package:ethan_ui/app_launch/flutter_error_report.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('overflow report names the widget chain and constraints only', (
    tester,
  ) async {
    FlutterErrorDetails? overflowDetails;
    final void Function(FlutterErrorDetails)? testHandler =
        FlutterError.onError;
    FlutterError.onError = (details) => overflowDetails = details;
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 50,
            child: Row(children: [SizedBox(width: 100, height: 10)]),
          ),
        ),
      ),
    );
    FlutterError.onError = testHandler;

    final String report = FlutterErrorReport(overflowDetails!).text;

    expect(report, startsWith('RenderFlex overflowed 50 px at the right'));
    expect(report, contains('space: 50 px wide available, 100 px needed'));
    expect(report, contains('widgets: Row ← SizedBox'));
    expect(
      report,
      matches(
        RegExp(r'source: Row \(\S*flutter_error_report_test\.dart:\d+:\d+\)'),
      ),
    );
    expect(report, isNot(contains('Consider applying')));
    expect(report, isNot(contains('BoxConstraints')));
  });

  test('plain exception report names the nearest app frames', () {
    final report = FlutterErrorReport(
      FlutterErrorDetails(
        exception: "type 'Null' is not a subtype of type 'double'",
        stack: StackTrace.fromString(
          '#0      _cast (dart:core)\n'
          '#1      SpendPaceCard.build (package:finances/ui/spend_pace_card.dart:88:14)\n'
          '#2      StatelessElement.build (package:flutter/src/widgets/framework.dart:5000:12)\n'
          '#3      Other.call (package:ethan_ui/widgets/other.dart:9:3)\n',
        ),
      ),
    ).text;

    expect(
      report,
      'type \'Null\' is not a subtype of type \'double\'\n'
      '  at: SpendPaceCard.build (package:finances/ui/spend_pace_card.dart:88:14)\n'
      '  at: Other.call (package:ethan_ui/widgets/other.dart:9:3)',
    );
  });
}
