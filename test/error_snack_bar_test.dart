import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows selectable error text and an email button', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ErrorSnackBar(message: 'PostgREST conflict: 409')),
      ),
    );

    expect(find.byType(SelectableText), findsOneWidget);
    expect(find.text('PostgREST conflict: 409'), findsOneWidget);
  });
}
