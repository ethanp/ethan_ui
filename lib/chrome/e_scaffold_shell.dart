import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_layout.dart';
import 'e_overlaid_tab_bar.dart';
import 'e_tab_bar.dart';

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
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // The backdrop wraps the whole Scaffold, not just its body, so a
    // transparent app bar sits on the same gradient and glow as the content
    // below it instead of on a flat, darker band.
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: EColors.scaffoldGradient),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: EColors.ambientEmberGlowGradient,
            ),
          ),
          const Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              height: 240,
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: EColors.ambientGlowGradient,
                ),
              ),
            ),
          ),
          Scaffold(
            backgroundColor: Colors.transparent,
            extendBody: bottomBar != null,
            appBar: appBar,
            floatingActionButton: floatingActionButton,
            bottomNavigationBar: bottomBar,
            body: Align(
              alignment: Alignment.topCenter,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: contentMaxWidth,
                      minHeight: constraints.maxHeight,
                      maxHeight: constraints.maxHeight,
                    ),
                    child: _bodyWithOverlaidTabBar(context),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bodyWithOverlaidTabBar(BuildContext context) {
    if (bottomBar == null) return body;
    final MediaQueryData media = MediaQuery.of(context);
    final double bottomInset = media.padding.bottom > ETabBar.occupiedHeight
        ? media.padding.bottom
        : ETabBar.occupiedHeight;
    return EOverlaidTabBar(
      height: ETabBar.occupiedHeight,
      child: MediaQuery(
        data: media.copyWith(
          padding: media.padding.copyWith(bottom: bottomInset),
        ),
        child: body,
      ),
    );
  }
}
