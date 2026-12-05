import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ethan_ui/ethan_ui.dart';

void main() {
  testWidgets('A short pull clears its cue without refreshing', (tester) async {
    int refreshCount = 0;
    await tester.pumpWidget(_Gallery(onRefresh: () async => refreshCount++));

    final TestGesture pull = await tester.startGesture(const Offset(100, 100));
    await pull.moveBy(const Offset(0, 30));
    await pull.moveBy(const Offset(0, 5));
    await tester.pump();
    final ring = find.byType(CircularProgressIndicator);
    final double initialProgress = tester
        .widget<CircularProgressIndicator>(ring)
        .value!;
    expect(initialProgress, inExclusiveRange(0.0, 1.0));
    expect(find.byIcon(Icons.arrow_downward_rounded), findsOneWidget);
    expect(find.text('Release to refresh'), findsNothing);

    await pull.moveBy(const Offset(0, 5));
    await tester.pump();
    expect(
      tester.widget<CircularProgressIndicator>(ring).value,
      inExclusiveRange(initialProgress, 1.0),
    );

    await pull.up();
    await tester.pumpAndSettle();
    expect(ring, findsNothing);
    expect(refreshCount, 0);

    await tester.fling(find.byType(GridView), const Offset(0, 65), 3500);
    await tester.pumpAndSettle();
    expect(refreshCount, 0);
  });

  testWidgets('Returning to the top edge clears the release cue', (
    tester,
  ) async {
    int refreshCount = 0;
    await tester.pumpWidget(_Gallery(onRefresh: () async => refreshCount++));

    final TestGesture pull = await tester.startGesture(const Offset(100, 100));
    await pull.moveBy(const Offset(0, 60));
    await pull.moveBy(const Offset(0, 240));
    await tester.pump();
    expect(find.text('Release to refresh'), findsOneWidget);

    await pull.moveBy(const Offset(0, -380));
    await tester.pump();
    expect(find.text('Release to refresh'), findsNothing);

    await pull.up();
    await tester.pumpAndSettle();
    expect(refreshCount, 0);
  });

  testWidgets('Reaching the threshold prompts release and taps once', (
    tester,
  ) async {
    final platform = tester.binding.defaultBinaryMessenger;
    final haptics = <Object?>[];
    platform.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
      return null;
    });
    addTearDown(
      () => platform.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    final refresh = Completer<void>();
    int refreshCount = 0;
    await tester.pumpWidget(
      _Gallery(
        onRefresh: () {
          refreshCount++;
          return refresh.future;
        },
      ),
    );

    final TestGesture pull = await tester.startGesture(const Offset(100, 100));
    // The 600-high test viewport arms at a pull of 50 (a twelfth of it). It used
    // to arm at 100, which took about 155 of finger travel on iOS physics.
    await pull.moveBy(const Offset(0, 30));
    await pull.moveBy(const Offset(0, 5));
    await tester.pump();
    expect(haptics, isEmpty);

    await pull.moveBy(const Offset(0, 40));
    await tester.pump();
    expect(find.byIcon(Icons.arrow_downward_rounded), findsNothing);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.text('Release to refresh'), findsOneWidget);
    expect(haptics, ['HapticFeedbackType.selectionClick']);
    expect(refreshCount, 0);

    await pull.moveBy(const Offset(0, 20));
    await tester.pump();
    expect(haptics, hasLength(1));

    await pull.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Release to refresh'), findsNothing);
    final ring = find.byType(CircularProgressIndicator);
    expect(tester.widget<CircularProgressIndicator>(ring).value, isNull);
    await tester.pump(const Duration(milliseconds: 200));
    expect(refreshCount, 1);

    refresh.complete();
    await tester.pumpAndSettle();
    expect(ring, findsNothing);
  });
}

class const _Gallery({required final RefreshCallback onRefresh})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: ThemeData(platform: TargetPlatform.iOS),
    home: Scaffold(
      body: EPullToRefresh(
        onRefresh: onRefresh,
        child: GridView.count(
          physics: const AlwaysScrollableScrollPhysics(),
          crossAxisCount: 3,
          children: const [SizedBox()],
        ),
      ),
    ),
  );
}
