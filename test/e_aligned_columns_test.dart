import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const columns = EAlignedColumns(
    widths: {'identity': 100.0, 'status': 50.0},
    gap: 10.0,
  );
  const line = ['identity', 'status'];

  test('preserves natural widths and reserves gaps before fitting', () {
    expect(columns.fittedTo(200).widths, columns.widths);
    expect(columns.fittedTo(85).widths, {'identity': 50, 'status': 25});
    expect(columns.fittedTo(85).lineWidth(line), 85);
    expect(columns.lineWidth([]), 0);
  });

  testWidgets('a missing cell leaves the status aligned with its header', (
    tester,
  ) async {
    const heading = Key('status header');
    const status = Key('status');
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: columns.line(line, {
                'identity': const SizedBox(),
                'status': const SizedBox(key: heading, height: 10),
              }),
            ),
            Row(
              children: columns.line(line, {
                'status': const SizedBox(key: status, height: 10),
              }),
            ),
          ],
        ),
      ),
    );

    expect(tester.getTopLeft(find.byKey(status)).dx, 110);
    expect(
      tester.getTopLeft(find.byKey(status)).dx,
      tester.getTopLeft(find.byKey(heading)).dx,
    );
  });
}
