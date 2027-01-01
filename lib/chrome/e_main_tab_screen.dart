import 'package:material_ui/material_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';

import 'e_scaffold_shell.dart';
import 'e_tab_bar.dart';

/// One bottom tab: its [ETabBar] entry and the root [screen] of its stack.
class const EMainTab({
  required final IconData icon,
  required final String label,
  required final Widget screen,
});

/// An app's main tabs: an [ETabBar] over one navigation stack per tab, so
/// each tab keeps its pushed routes while another is showing. Reselecting
/// the current tab pops its stack to the root. [wrapTabScreen] decorates
/// every tab's root screen, e.g. with an app-wide banner. Each notification of
/// [returnToFirstTab] shows the first tab at its root, e.g. for a link that
/// opens something there.
class const EMainTabScreen({
  super.key,
  required final List<EMainTab> tabs,
  final Widget Function(Widget screen)? wrapTabScreen,
  final Listenable? returnToFirstTab,
}) extends StatefulWidget {
  @override
  State<EMainTabScreen> createState() => _EMainTabScreenState();
}

class _EMainTabScreenState() extends State<EMainTabScreen> {
  int _selectedTabIndex = 0;
  late final List<GlobalKey<NavigatorState>> _tabNavigatorKeys = List.generate(
    widget.tabs.length,
    (_) => GlobalKey<NavigatorState>(),
  );

  @override
  void initState() {
    super.initState();
    widget.returnToFirstTab?.addListener(_returnToFirstTab);
  }

  @override
  void didUpdateWidget(EMainTabScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.returnToFirstTab == widget.returnToFirstTab) return;
    oldWidget.returnToFirstTab?.removeListener(_returnToFirstTab);
    widget.returnToFirstTab?.addListener(_returnToFirstTab);
  }

  @override
  void dispose() {
    widget.returnToFirstTab?.removeListener(_returnToFirstTab);
    super.dispose();
  }

  void _returnToFirstTab() {
    _tabNavigatorKeys.first.currentState?.popUntil((route) => route.isFirst);
    setState(() => _selectedTabIndex = 0);
  }

  @override
  Widget build(BuildContext context) {
    return EScaffoldShell(
      contentMaxWidth: double.infinity,
      bottomBar: ETabBar(
        selectedIndex: _selectedTabIndex,
        tabs: widget.tabs.mapL((tab) => ETab(icon: tab.icon, label: tab.label)),
        onSelected: _showTabOrPopItToRoot,
      ),
      body: IndexedStack(
        index: _selectedTabIndex,
        // IndexedStack leaves hidden tabs animating, and every one of those
        // frames redraws the whole window.
        children: [
          for (var tabIndex = 0; tabIndex < widget.tabs.length; tabIndex++)
            TickerMode(
              enabled: tabIndex == _selectedTabIndex,
              child: _tabStack(tabIndex),
            ),
        ],
      ),
    );
  }

  void _showTabOrPopItToRoot(int index) {
    if (index == _selectedTabIndex) {
      _tabNavigatorKeys[index].currentState?.popUntil((route) => route.isFirst);
      return;
    }
    setState(() => _selectedTabIndex = index);
  }

  Widget _tabStack(int tabIndex) {
    final Widget screen = widget.tabs[tabIndex].screen;
    return Navigator(
      key: _tabNavigatorKeys[tabIndex],
      onGenerateRoute: (settings) => MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => widget.wrapTabScreen?.call(screen) ?? screen,
      ),
    );
  }
}
