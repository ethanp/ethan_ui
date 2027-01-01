import 'package:material_ui/material_ui.dart';

import '../theme/e_layout.dart';
import '../widgets/e_selection_area.dart';

/// A page's vertical list. [padding] is the page's own spacing; the space for
/// whatever covers the bottom of the screen (tab bar, home indicator) is added
/// on top of it, so the last item always scrolls clear.
class const EPageList.separated({
  super.key,
  required final int itemCount,
  required final IndexedWidgetBuilder itemBuilder,
  required final IndexedWidgetBuilder separatorBuilder,
  final EdgeInsets padding = ELayout.pagePadding,
  final ScrollController? controller,
  final ScrollPhysics? physics,
  final ScrollViewKeyboardDismissBehavior? keyboardDismissBehavior,
  final ScrollCacheExtent? scrollCacheExtent,
}) extends StatelessWidget {
  new({
    Key? key,
    required List<Widget> children,
    EdgeInsets padding = ELayout.pagePadding,
    ScrollController? controller,
    ScrollPhysics? physics,
    ScrollViewKeyboardDismissBehavior? keyboardDismissBehavior,
    ScrollCacheExtent? scrollCacheExtent,
  }) : this.builder(
         key: key,
         itemCount: children.length,
         itemBuilder: (_, index) => children[index],
         padding: padding,
         controller: controller,
         physics: physics,
         keyboardDismissBehavior: keyboardDismissBehavior,
         scrollCacheExtent: scrollCacheExtent,
       );

  const new builder({
    Key? key,
    required int itemCount,
    required IndexedWidgetBuilder itemBuilder,
    EdgeInsets padding = ELayout.pagePadding,
    ScrollController? controller,
    ScrollPhysics? physics,
    ScrollViewKeyboardDismissBehavior? keyboardDismissBehavior,
    ScrollCacheExtent? scrollCacheExtent,
  }) : this.separated(
         key: key,
         itemCount: itemCount,
         itemBuilder: itemBuilder,
         separatorBuilder: _noSeparator,
         padding: padding,
         controller: controller,
         physics: physics,
         keyboardDismissBehavior: keyboardDismissBehavior,
         scrollCacheExtent: scrollCacheExtent,
       );

  static Widget _noSeparator(BuildContext context, int index) =>
      const SizedBox.shrink();

  @override
  Widget build(BuildContext context) => ListView.separated(
    controller: controller,
    physics: physics,
    keyboardDismissBehavior: keyboardDismissBehavior,
    scrollCacheExtent: scrollCacheExtent,
    padding: padding.plusBottomInset(context),
    itemCount: itemCount,
    itemBuilder: itemBuilder,
    separatorBuilder: separatorBuilder,
  );
}

/// A page that scrolls one [child], cleared of the bottom bar like [EPageList].
/// Its text can be selected and copied, and one drag runs across everything on
/// it, so nothing inside has to ask for that. Inside an existing
/// [SelectionArea] it joins that one.
class const EPageScrollView({
  super.key,
  required final Widget child,
  final EdgeInsets padding = ELayout.pagePadding,
  final ScrollController? controller,
  final ScrollPhysics? physics,
  final ScrollViewKeyboardDismissBehavior? keyboardDismissBehavior,

  /// False for a page of things to act on rather than read, such as a list of
  /// rows to open.
  final bool selectable = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: controller,
    physics: physics,
    keyboardDismissBehavior: keyboardDismissBehavior,
    padding: padding.plusBottomInset(context),
    child: !selectable || SelectionContainer.maybeOf(context) != null
        ? child
        : ESelectionArea(child: child),
  );
}

/// A page made of [slivers]. The bottom bar's space is appended after the last
/// one, so the slivers carry only their own spacing.
class const EPageSliverScrollView({
  super.key,
  required final List<Widget> slivers,
  final ScrollController? controller,
  final ScrollPhysics? physics,
  final bool? primary,
  final ScrollViewKeyboardDismissBehavior? keyboardDismissBehavior,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomScrollView(
    controller: controller,
    physics: physics,
    primary: primary,
    keyboardDismissBehavior: keyboardDismissBehavior,
    slivers: [
      ...slivers,
      SliverToBoxAdapter(
        child: SizedBox(height: MediaQuery.paddingOf(context).bottom),
      ),
    ],
  );
}
