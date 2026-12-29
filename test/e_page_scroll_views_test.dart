import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_ui/testing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final List<Widget> rows = [
    for (var row = 0; row < 60; row++)
      SizedBox(height: 40, child: Text('$row')),
  ];
  final Map<String, Widget> pages = {
    'list': EPageList(children: rows),
    'single scroll view': EPageScrollView(child: Column(children: rows)),
    'sliver page': EPageSliverScrollView(
      slivers: [SliverList.list(children: rows)],
    ),
  };

  for (final MapEntry(key: name, value: page) in pages.entries) {
    for (final double sidebarWidth in [0, 80]) {
      testWidgets('$name ends above the tab bar, sidebar $sidebarWidth', (
        tester,
      ) async {
        EScreenFixture.ethansIphone.apply(tester);
        try {
          await tester.pumpWidget(
            MaterialApp(
              home: EScaffoldShell(
                sidebar: EShellSidebar(width: sidebarWidth, child: null),
                bottomBar: ETabBar(
                  tabs: const [
                    ETab(icon: Icons.home, label: 'Home'),
                    ETab(icon: Icons.list, label: 'List'),
                  ],
                  selectedIndex: 0,
                  onSelected: (_) {},
                ),
                body: page,
              ),
            ),
          );
          await expectPageEndClearsBottomBar(tester);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });
    }
  }

  group('selection', () {
    Future<void> showPage(WidgetTester tester, Widget page) =>
        tester.pumpWidget(MaterialApp(home: Scaffold(body: page)));

    bool isSelectable(WidgetTester tester) =>
        SelectionContainer.maybeOf(
          tester.element(find.text('Find the leak')),
        ) !=
        null;

    testWidgets('what a page says can be selected', (tester) async {
      await showPage(
        tester,
        const EPageScrollView(child: Text('Find the leak')),
      );
      expect(isSelectable(tester), isTrue);
    });

    testWidgets('a page of things to act on selects nothing', (tester) async {
      await showPage(
        tester,
        const EPageScrollView(selectable: false, child: Text('Find the leak')),
      );
      expect(isSelectable(tester), isFalse);
    });

    testWidgets('a page inside a selection joins it', (tester) async {
      await showPage(
        tester,
        const SelectionArea(
          child: EPageScrollView(child: Text('Find the leak')),
        ),
      );
      expect(find.byType(SelectionArea), findsOneWidget);
    });
  });
}
