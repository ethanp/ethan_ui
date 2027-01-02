import 'package:ethan_ui/chrome/e_scaffold_backdrop.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// In a file of its own: once loaded, the shader stays for the whole run.
void main() {
  setUpAll(ETheme.loadFontsForWidgetTests);

  testWidgets('a backdrop does not load the dither shader when only fonts '
      'were asked for', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: EScaffoldBackdrop()));
    for (var frame = 0; frame < 10; frame++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(EScaffoldBackdrop.sizeSettleTime);
    }
    expect(EDitheredGradient.shaderLoad.value, isNull);
  });
}
