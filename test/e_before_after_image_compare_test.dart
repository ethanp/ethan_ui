import 'dart:typed_data';

import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _onePixelPng = Uint8List.fromList([
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

const _dividerHandle = ValueKey<String>('before-after-divider-handle');

Future<void> _pumpCompare(WidgetTester tester, Widget compare) async {
  await tester.pumpWidget(compare);
  await tester.runAsync(
    () => precacheImage(
      MemoryImage(_onePixelPng),
      tester.element(find.byType(EBeforeAfterImageCompare)),
    ),
  );
  await tester.pumpAndSettle();
}

Widget _compare({
  ValueChanged<EBeforeAfterCompareMode>? onModeChanged,
  ValueChanged<double>? onDividerChanged,
  double initialFadeAmount = 0.0,
  double initialDividerPosition = 0.5,
}) {
  return MaterialApp(
    home: Scaffold(
      body: EBeforeAfterImageCompare(
        beforeBytes: _onePixelPng,
        afterBytes: _onePixelPng,
        initialFadeAmount: initialFadeAmount,
        initialDividerPosition: initialDividerPosition,
        onModeChanged: onModeChanged ?? (_) {},
        onDividerChanged: onDividerChanged,
      ),
    ),
  );
}

void main() {
  testWidgets(
    'mode toggle cycles fade, divider, then old and new side by side',
    (tester) async {
      EBeforeAfterCompareMode? switchedTo;
      await _pumpCompare(
        tester,
        _compare(onModeChanged: (mode) => switchedTo = mode),
      );
      expect(find.byKey(_dividerHandle), findsNothing);

      await tester.tap(find.byTooltip('Divider'));
      await tester.pumpAndSettle();
      expect(switchedTo, EBeforeAfterCompareMode.divider);
      expect(find.byKey(_dividerHandle), findsOneWidget);

      await tester.tap(find.byTooltip('Side By Side'));
      await tester.pumpAndSettle();
      expect(switchedTo, EBeforeAfterCompareMode.sideBySide);
      expect(find.byKey(_dividerHandle), findsNothing);
      expect(find.byType(Slider), findsNothing);
      expect(find.byType(Image), findsNWidgets(2));
      expect(find.text('OLD'), findsOneWidget);
      expect(find.text('NEW'), findsOneWidget);

      await tester.tap(find.byTooltip('Fade'));
      await tester.pumpAndSettle();
      expect(switchedTo, EBeforeAfterCompareMode.fade);
    },
  );

  testWidgets('each mode keeps its own slider value', (tester) async {
    await _pumpCompare(
      tester,
      _compare(initialFadeAmount: 0.4, initialDividerPosition: 0.7),
    );
    expect(tester.widget<Slider>(find.byType(Slider)).value, 0.4);

    await tester.tap(find.byTooltip('Divider'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Slider>(find.byType(Slider)).value,
      closeTo(0.3, 0.001),
    );
  });

  testWidgets('dragging the divider changes the revealed fraction', (
    tester,
  ) async {
    final dividerPositions = <double>[];
    await _pumpCompare(
      tester,
      _compare(onDividerChanged: dividerPositions.add),
    );
    await tester.tap(find.byTooltip('Divider'));
    await tester.pumpAndSettle();

    await tester.drag(find.byKey(_dividerHandle), const Offset(80, 0));
    await tester.pumpAndSettle();
    expect(dividerPositions, isNotEmpty);
    expect(dividerPositions.last, greaterThan(0.5));
    expect(
      tester.widget<Slider>(find.byType(Slider)).value,
      closeTo(1 - dividerPositions.last, 0.001),
    );

    await tester.drag(find.byKey(_dividerHandle), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(dividerPositions.last, lessThan(0.5));
  });
}
