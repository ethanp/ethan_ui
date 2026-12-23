import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Copy sends the stack trace and earlier log, not just the text', (
    tester,
  ) async {
    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (methodCall) async {
        if (methodCall.method == 'Clipboard.setData') {
          copiedText = (methodCall.arguments as Map)['text'] as String;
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
    addTearDown(appLogBuffer.clear);
    appLogBuffer.record(
      component: 'Goals',
      level: AppLogLevel.info,
      message: 'opened goal form',
    );
    final StateError diskFull = StateError('disk full');
    final StackTrace stackTrace = StackTrace.fromString(
      '#0      GoalsDao.save (package:workouts/goals_dao.dart:12:3)',
    );
    appLogBuffer.record(
      component: 'Goals',
      level: AppLogLevel.error,
      message: 'own entry of this error',
      error: diskFull,
      stackTrace: stackTrace,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErrorSnackBar(
            error: AppError('Save goal', diskFull, stackTrace),
            emailSubject: 'Workouts error',
          ),
        ),
      ),
    );
    expect(find.text('Save goal: Bad state: disk full'), findsOneWidget);

    await tester.tap(find.text('Copy'));
    await tester.pump();

    expect(copiedText, contains('Save goal: Bad state: disk full'));
    expect(copiedText, contains('Workouts error on '));
    expect(copiedText, contains('goals_dao.dart:12:3'));
    expect(copiedText, contains('opened goal form'));
    expect(copiedText, isNot(contains('own entry of this error')));
  });
}
