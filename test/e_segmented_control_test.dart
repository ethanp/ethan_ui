import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_ui/testing.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(ETheme.loadAssetsForWidgetTests);

  Future<void> pumpBottomBar(
    WidgetTester tester, {
    required EScreenFixture screen,
    int alertCount = 0,
  }) async {
    screen.apply(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: ETheme.material3Dark,
        home: Align(
          alignment: Alignment.bottomCenter,
          child: EFrostedBottomBar(
            child: ESegmentedControl(
              selectedIndex: 0,
              onSelected: (_) {},
              segments: [
                const ESegment(icon: Icons.rocket_launch, label: 'Deploy'),
                const ESegment(icon: Icons.layers, label: 'Queue · 3'),
                ESegment(
                  icon: Icons.history,
                  label: 'History',
                  badge: ETabBadge(
                    count: alertCount,
                    meaning: ETabBadgeMeaning.needsAttention,
                  ),
                ),
                const ESegment(icon: Icons.storage, label: 'Backups'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void expectNoLabelCutOff(WidgetTester tester) {
    expect(tester.takeException(), isNull);
    for (final paragraph in tester.renderObjectList<RenderParagraph>(
      find.byType(RichText),
    )) {
      expect(
        paragraph.didExceedMaxLines,
        isFalse,
        reason: paragraph.text.toPlainText(),
      );
    }
  }

  testWidgets('icons go above labels where labels would be cut off', (
    tester,
  ) async {
    await pumpBottomBar(tester, screen: EScreenFixture.ethansIphone);
    expectNoLabelCutOff(tester);
    expect(
      tester.getCenter(find.byIcon(Icons.history)).dy,
      lessThan(tester.getTopLeft(find.text('History')).dy),
    );
  });

  testWidgets('icons sit beside labels in a wide window', (tester) async {
    await pumpBottomBar(
      tester,
      screen: EScreenFixture.macWindow(width: 1200, height: 300),
    );
    expectNoLabelCutOff(tester);
    expect(
      tester.getCenter(find.byIcon(Icons.history)).dx,
      lessThan(tester.getTopLeft(find.text('History')).dx),
    );
  });

  testWidgets('an alert count shows only above zero', (tester) async {
    await pumpBottomBar(tester, screen: EScreenFixture.ethansIphone);
    expect(find.byType(Badge), findsNothing);
    await pumpBottomBar(
      tester,
      screen: EScreenFixture.ethansIphone,
      alertCount: 2,
    );
    expect(find.text('2'), findsOneWidget);
    expectNoLabelCutOff(tester);
  });
}
