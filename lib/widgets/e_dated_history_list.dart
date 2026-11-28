import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import 'e_history_date_scrubber.dart';

/// A newest-first (or any date-ordered) list of history rows with the
/// [EHistoryDateScrubber] on its right edge. This is how a history screen
/// onboards the scrubber: hand over the items, say which date each row
/// belongs to, and build the rows.
///
/// [items] must already be in display order, and each row counts equally
/// toward scroll position. When [onRefresh] is set the list supports
/// pull-to-refresh. Owns its own scroll controller.
class const EDatedHistoryList<T>({
  required final List<T> items,
  required final DateTime Function(T item) dateOf,
  required final Widget Function(BuildContext context, T item) itemBuilder,
  final double separatorHeight = 0,
  final EdgeInsetsGeometry? padding,
  final Future<void> Function()? onRefresh,
}) extends StatefulWidget {
  @override
  State<EDatedHistoryList<T>> createState() => _EDatedHistoryListState<T>();
}

class _EDatedHistoryListState<T>() extends State<EDatedHistoryList<T>> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Future<void> Function()? onRefresh = widget.onRefresh;
    final Widget scrubbedList = EHistoryDateScrubber(
      days: widget.items.mapL(
        (item) =>
            EHistoryDateScrubberDay(date: widget.dateOf(item), itemCount: 1),
      ),
      scrollController: _scrollController,
      child: _list(),
    );
    if (onRefresh == null) return scrubbedList;
    return RefreshIndicator(
      color: EColors.accentGlow,
      backgroundColor: EColors.surface,
      onRefresh: onRefresh,
      child: scrubbedList,
    );
  }

  Widget _list() {
    return ListView.separated(
      controller: _scrollController,
      physics: widget.onRefresh == null
          ? null
          : const AlwaysScrollableScrollPhysics(),
      padding: widget.padding,
      itemCount: widget.items.length,
      separatorBuilder: (context, index) =>
          SizedBox(height: widget.separatorHeight),
      itemBuilder: (context, index) =>
          widget.itemBuilder(context, widget.items[index]),
    );
  }
}
