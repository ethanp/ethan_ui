import 'package:ethan_ui/chrome/e_scaffold_backdrop.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a backdrop does not load the dither shader when only fonts '
      'were asked for, even after a test that loaded it', (tester) async {
    await tester.runAsync(() async {
      await ETheme.loadAssetsForWidgetTests();
      expect(EDitheredGradient.shaderLoad.value, isNotNull);
      await ETheme.loadFontsForWidgetTests();
    });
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
