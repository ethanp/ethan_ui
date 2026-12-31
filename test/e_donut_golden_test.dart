import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_ui/testing.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Renders donuts with made-up data shaped like real app data (one big
/// slice, a mid one, thin ones; wide two-line labels) so label placement can
/// be judged by eye. Regenerate with `flutter test --update-goldens
/// test/e_donut_golden_test.dart`.
void main() {
  setUpAll(ETheme.loadAssetsForWidgetTests);

  const binLikeSlices = [
    EDonutSlice(value: 9, color: Color(0xFFD9AE58), label: 'Plums\n9%'),
    EDonutSlice(
      value: 24,
      color: Color(0xFFB08A68),
      label: 'Elderberries\n24%',
      labelColor: Color(0xFFCDEFD5),
    ),
    EDonutSlice(
      value: 63,
      color: Color(0xFF8C5B40),
      label: 'Cherries\n63%',
      labelColor: Color(0xFFCDEFD5),
    ),
    EDonutSlice(value: 3, color: Color(0xFF7E3040), label: 'Grapefruit\n3%'),
  ];
  const sourceLikeSlices = [
    EDonutSlice(value: 53, color: Color(0xFF4F9C97), label: 'Northwest\n53%'),
    EDonutSlice(value: 45, color: Color(0xFF7D93B6), label: 'South\n45%'),
    EDonutSlice(value: 2, color: Color(0xFFA3C4A0), label: 'East\n2%'),
  ];

  testWidgetsAtScreenshotMoment('two donuts side by side, like a stats card', (tester) async {
    // The Mac sets labels 1.25x larger; match it so placement is judged on
    // real sizes.
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await _pumpDonuts(tester, const Size(880, 290), [
      binLikeSlices,
      sourceLikeSlices,
    ]);
    await expectLater(
      find.byKey(const ValueKey('donuts')),
      matchesGoldenFile('goldens/donut_labels_side_by_side.png'),
    );
  });

  testWidgetsAtScreenshotMoment('one donut on a phone-width card', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await _pumpDonuts(tester, const Size(360, 280), [binLikeSlices]);
    await expectLater(
      find.byKey(const ValueKey('donuts')),
      matchesGoldenFile('goldens/donut_labels_phone.png'),
    );
  });
}

Future<void> _pumpDonuts(
  WidgetTester tester,
  Size surfaceSize,
  List<List<EDonutSlice>> donuts,
) async {
  await tester.binding.setSurfaceSize(surfaceSize);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: EColors.surface,
        body: RepaintBoundary(
          key: const ValueKey('donuts'),
          child: ColoredBox(
            color: EColors.surface,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: donuts.mapL(
                  (slices) => Expanded(
                    child: EDonut(
                      slices: slices,
                      thickness: 60,
                      gapRadians: 0.02,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}
