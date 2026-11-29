import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(appLogBuffer.clear);

  testWidgets('EAppLogViewer builds selectable logs under MaterialApp', (
    tester,
  ) async {
    _seedLogs();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(height: 400, child: EAppLogViewer()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('INFO|Test'), findsOneWidget);
    expect(find.textContaining('ERROR|Test'), findsOneWidget);
    expect(find.byType(SelectableRegion), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byIcon(Icons.clear_all), findsOneWidget);
  });

  testWidgets('recording a log during build does not assert', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              Expanded(child: EAppLogViewer()),
              Expanded(
                child: Builder(
                  builder: (context) {
                    appLogBuffer.record(
                      component: 'DuringBuild',
                      level: AppLogLevel.info,
                      message: 'logged while Expanded is building',
                    );
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.textContaining('logged while Expanded is building'),
      findsOneWidget,
    );
  });
}

void _seedLogs() {
  appLogBuffer.record(
    component: 'Test',
    level: AppLogLevel.info,
    message: 'hello selectable',
  );
  appLogBuffer.record(
    component: 'Test',
    level: AppLogLevel.error,
    message: 'boom',
  );
}
