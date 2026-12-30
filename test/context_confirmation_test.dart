import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final (button, isConfirmed) in [('Delete', true), ('Cancel', false)]) {
    testWidgets('$button answers $isConfirmed', (tester) async {
      bool? answered;
      await tester.pumpWidget(
        MaterialApp(theme: ETheme.material3Dark, home: const Scaffold()),
      );
      tester
          .element(find.byType(Scaffold))
          .confirm(
            title: 'Delete note?',
            message: 'It goes away on every device.',
            actionLabel: 'Delete',
            isDestructive: true,
          )
          .then((answer) => answered = answer);
      await tester.pumpAndSettle();
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      expect(answered, isConfirmed);
      expect(find.byType(AlertDialog), findsNothing);
    });
  }
}
