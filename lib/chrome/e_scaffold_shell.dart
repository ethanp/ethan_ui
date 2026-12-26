import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_dithered_gradient.dart';
import '../theme/e_layout.dart';

/// A column beside the body, such as a desktop navigation rail. A zero [width]
/// hides it without rebuilding the body.
class const EShellSidebar({
  required final double width,
  required final Widget? child,
});

/// A notice about the whole app, such as a lost connection, that every
/// [EScaffoldShell] below shows full width under its app bar. Mount it above
/// the app's navigator so pushed routes show it too. A [notice] with nothing
/// to say takes no height.
class const EShellNotice({
  super.key,
  required final Widget notice,
  required super.child,
}) extends InheritedWidget {
  static Widget? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EShellNotice>()?.notice;

  @override
  bool updateShouldNotify(EShellNotice oldWidget) => notice != oldWidget.notice;
}

/// Standard screen shell: dark backdrop lit by a cool teal glow from the top
/// and a warm ember glow from the lower right, plus a centered content column.
///
/// Domain screens supply [appBar] / [body] / [bottomBar] without re-stating
/// gradients or max-width constraints.
class const EScaffoldShell({
  super.key,
  required final Widget body,
  final PreferredSizeWidget? appBar,
  final Widget? bottomBar,
  final double contentMaxWidth = ELayout.contentMaxWidth,
  final Widget? floatingActionButton,
  final EShellSidebar? sidebar,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // The backdrop wraps the whole Scaffold, not just its body, so a
    // transparent app bar sits on the same gradient and glow as the content
    // below it instead of on a flat, darker band.
    return ColoredBox(
      color: EColors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const EDitheredGradient(gradient: EColors.scaffoldGradient),
          const EDitheredGradient(gradient: EColors.ambientEmberGlowGradient),
          const Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              height: 240,
              width: double.infinity,
              child: EDitheredGradient(gradient: EColors.ambientGlowGradient),
            ),
          ),
          Scaffold(
            backgroundColor: Colors.transparent,
            // The bar is frosted, so content scrolls on beneath it. Scaffold
            // raises the body's bottom safe-area inset to the bar's height;
            // scroll views clear it with `EdgeInsets.plusBottomInset`.
            extendBody: bottomBar != null,
            appBar: appBar,
            floatingActionButton: floatingActionButton,
            bottomNavigationBar: bottomBar,
            // The notice's slot is always there, so one appearing does not
            // rebuild the body from scratch.
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EShellNotice.maybeOf(context) ?? const SizedBox.shrink(),
                Expanded(child: _centeredBody()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _centeredBody() {
    return Align(
      alignment: Alignment.topCenter,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: contentMaxWidth,
              minHeight: constraints.maxHeight,
              maxHeight: constraints.maxHeight,
            ),
            child: _bodyBesideSidebar(context),
          );
        },
      ),
    );
  }

  /// Tells [body] the width left beside the sidebar. [context] must be under
  /// the Scaffold, whose bottom padding covers the bottom bar; any context
  /// above it only knows the home indicator.
  Widget _bodyBesideSidebar(BuildContext context) {
    final EShellSidebar? sidebar = this.sidebar;
    if (sidebar == null) return body;
    final MediaQueryData screen = MediaQuery.of(context);
    return Row(
      children: [
        SizedBox(width: sidebar.width, child: sidebar.child),
        Expanded(
          child: MediaQuery(
            data: screen.copyWith(
              size: Size(screen.size.width - sidebar.width, screen.size.height),
            ),
            child: body,
          ),
        ),
      ],
    );
  }
}
