import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('EBalancedRowsColumnCount', () {
    const fiveTiles = EBalancedRowsColumnCount(
      tileCount: 5,
      minTileWidth: 200,
      gutter: 10,
    );

    test(
      'uses the fewest rows, then the fewest columns for that many rows',
      () {
        expect(fiveTiles.forWidth(150), 1);
        expect(fiveTiles.forWidth(409), 1);
        expect(fiveTiles.forWidth(410), 2); // 2 + 2 + 1
        expect(fiveTiles.forWidth(620), 3); // 3 + 2
        // 4 fit, but 4 + 1 needs as many rows as 3 + 2.
        expect(fiveTiles.forWidth(830), 3);
        expect(fiveTiles.forWidth(1040), 5);
      },
    );

    test('six tiles go 1, 2, 3, or 6 across', () {
      const sixTiles = EBalancedRowsColumnCount(
        tileCount: 6,
        minTileWidth: 200,
        gutter: 10,
      );
      expect(sixTiles.forWidth(300), 1);
      expect(sixTiles.forWidth(500), 2);
      expect(sixTiles.forWidth(1100), 3);
      expect(sixTiles.forWidth(1250), 6);
    });

    test('a single tile is one column', () {
      const oneTile = EBalancedRowsColumnCount(
        tileCount: 1,
        minTileWidth: 100,
        gutter: 0,
      );
      expect(oneTile.forWidth(5000), 1);
    });
  });

  group('EWidthScaledTypeBounds', () {
    const bounds = EWidthScaledTypeBounds(
      referenceWidth: 300,
      minScale: 1.0,
      maxScale: 1.4,
    );

    test('scale follows width within the bounds', () {
      expect(bounds.scaleForWidth(200), 1.0);
      expect(bounds.scaleForWidth(360), closeTo(1.2, 1e-9));
      expect(bounds.scaleForWidth(3000), 1.4);
      expect(bounds.scaleForWidth(double.infinity), 1.0);
    });

    test('reference width grows with the macOS type scale', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      expect(bounds.scaleForWidth(375), 1.0);
      expect(bounds.scaleForWidth(450), closeTo(1.2, 1e-9));
    });
  });

  test('EWidthTypeScale.apply changes only the font size', () {
    const style = TextStyle(fontSize: 10, letterSpacing: 1.4, height: 1.5);
    final TextStyle scaled = const EWidthTypeScale(1.5).apply(style);
    expect(scaled.fontSize, 15);
    expect(scaled.letterSpacing, 1.4);
    expect(scaled.height, 1.5);
  });

  testWidgets('type scale is 1.0 outside any EWidthScaledType', (tester) async {
    late EWidthTypeScale typeScale;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          typeScale = EWidthScaledType.of(context);
          return const SizedBox();
        },
      ),
    );
    expect(typeScale.scale, 1.0);
  });

  for (final double width in [430, 640, 1280, 2560]) {
    testWidgets('five tiles lay out without overflow at $width', (
      tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(Size(width, 1200));
      final List<int> columnCounts = [];
      final List<double> scales = [];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: EBalancedRowsTileGrid(
                minTileWidth: 200,
                tileTypeScale: const EWidthScaledTypeBounds(
                  referenceWidth: 300,
                ),
                tiles: List.generate(
                  5,
                  (tileIndex) => Builder(
                    builder: (context) {
                      columnCounts.add(
                        EBalancedRowsTileGrid.columnCountOf(context),
                      );
                      scales.add(EWidthScaledType.of(context).scale);
                      return EAlignedFigureColumns(
                        labelStyle: const TextStyle(fontSize: 12),
                        columnHeaders: const ['2y', '1y', '6mo'],
                        rows: [
                          EFigureRow(
                            label: 'tile $tileIndex',
                            figures: List.generate(
                              3,
                              (_) => const Text('\$12,345 /mo'),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(columnCounts.toSet().length, 1);
      expect(scales.every((scale) => scale >= 1.0 && scale <= 1.4), isTrue);
    });
  }

  testWidgets('row labels fit at a large system text size', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
          child: Scaffold(
            body: EAlignedFigureColumns(
              labelStyle: const TextStyle(fontSize: 12),
              rows: [
                EFigureRow(label: 'of pay', figures: const [Text('47%')]),
                EFigureRow(label: 'target', figures: const [Text('\$9.8k')]),
              ],
            ),
          ),
        ),
      ),
    );
    for (final label in ['of pay', 'target']) {
      final RenderParagraph labelParagraph = tester.renderObject(
        find.text(label),
      );
      expect(labelParagraph.didExceedMaxLines, isFalse, reason: label);
    }
  });

  testWidgets('a readable measure in an equal-height row does not overflow', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(2000, 800));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: EBalancedRowsTileGrid(
              minTileWidth: 200,
              tiles: [
                Column(
                  children: [
                    EReadableMeasure(maxWidth: 120, child: Text('word ' * 60)),
                  ],
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
