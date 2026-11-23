import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('forDigits width fits measured figures plus chrome', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ETheme.material3Dark,
        home: const Scaffold(
          body: Center(child: ETextField.forDigits(count: 2)),
        ),
      ),
    );

    final Size fieldSize = tester.getSize(find.byType(ETextField));
    final BuildContext fieldContext = tester.element(find.byType(ETextField));
    final double figuresWidth = '88'.laidOutWidth(EText.body.medium);
    expect(
      fieldSize.width,
      greaterThanOrEqualTo(figuresWidth + ELayout.spaceMd * 2),
    );
    expect(fieldSize.width, ETextField.widthForDigitCount(fieldContext, 2));
    expect(
      ETextField.widthForDigitCount(fieldContext, 2),
      ETextField.widthForText(fieldContext, '88') +
          ELayout.spaceMd * 2 +
          EInput.outlineSm.borderSide.width * 2,
    );
  });
}
