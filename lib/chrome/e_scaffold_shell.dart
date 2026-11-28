import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_grain.dart';
import '../theme/e_layout.dart';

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
          const DecoratedBox(decoration: BoxDecoration(image: EGrain.image)),
          Scaffold(
            backgroundColor: Colors.transparent,
            // The bar is frosted, so content scrolls on beneath it. Scaffold
            // raises the body's bottom safe-area inset to the bar's height;
            // scroll views clear it with `EdgeInsets.plusBottomInset`.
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
                    child: body,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
