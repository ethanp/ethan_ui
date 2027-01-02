import 'package:ethan_ui/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a sheet that draws no surface of its own hides the screen', (
    tester,
  ) async {
    await ERenderedScreen.show(
      tester,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            builder: (_) => const ListTile(title: Text('Edit')),
          ),
          child: const Text('Behind the sheet'),
        ),
      ),
      body: (rendered) async {
        await tester.tap(find.text('Behind the sheet'));
        await rendered.settle();
        final Material sheetSurface = tester.widget(
          find
              .descendant(
                of: find.byType(BottomSheet),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(sheetSurface.color!.a, 1);
        await rendered.capture('sheet_without_its_own_surface');
      },
    );
  });
}
