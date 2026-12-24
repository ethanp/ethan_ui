import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_ui/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(ETheme.loadAssetsForWidgetTests);

  Future<void> pumpTabBar(WidgetTester tester, {ETabBadge? queueBadge}) async {
    EScreenFixture.ethansIphone.apply(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: ETheme.material3Dark,
        home: Align(
          alignment: Alignment.bottomCenter,
          child: ETabBar(
            selectedIndex: 0,
            onSelected: (_) {},
            tabs: [
              const ETab(icon: Icons.rocket_launch, label: 'Deploy'),
              ETab(icon: Icons.layers, label: 'Queue', badge: queueBadge),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('a badge shows its count without moving the tab', (tester) async {
    await pumpTabBar(tester);
    final Rect iconWithoutBadge = tester.getRect(find.byIcon(Icons.layers));
    final Rect barWithoutBadge = tester.getRect(find.byType(ETabBar));

    await pumpTabBar(
      tester,
      queueBadge: const ETabBadge(
        count: 12,
        meaning: ETabBadgeMeaning.inProgress,
      ),
    );
    expect(find.text('12'), findsOneWidget);
    expect(tester.getRect(find.byIcon(Icons.layers)), iconWithoutBadge);
    final Rect bar = tester.getRect(find.byType(ETabBar));
    expect(bar, barWithoutBadge);
    final Rect badge = tester.getRect(find.byType(Badge));
    expect(badge.top, greaterThanOrEqualTo(bar.top));
    expect(badge.right, lessThanOrEqualTo(bar.right));
  });

  testWidgets('a zero count draws no badge', (tester) async {
    await pumpTabBar(
      tester,
      queueBadge: const ETabBadge(
        count: 0,
        meaning: ETabBadgeMeaning.needsAttention,
      ),
    );
    expect(find.byType(Badge), findsNothing);
  });
}
