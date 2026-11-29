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
    expect(report, isNot(contains('Consider applying')));
    expect(report, isNot(contains('BoxConstraints')));
  });
}
