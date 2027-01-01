import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:ethan_ui/chrome/e_scaffold_backdrop.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final backdrop = find.descendant(
    of: find.byType(EScaffoldBackdrop),
    matching: find.byType(CustomPaint),
  );

  Future<void> pumpBackdrop(WidgetTester tester, Size windowSize) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = windowSize * 2;
    addTearDown(tester.view.reset);
    await tester.runAsync(EDitheredGradient.loadShaderForWidgetTests);
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(child: EScaffoldBackdrop()),
      ),
    );
  }

  Future<Uint8List> pixels(WidgetTester tester) async {
    final RenderRepaintBoundary boundary = tester.renderObject(
      find.byType(RepaintBoundary),
    );
    return (await tester.runAsync(() async {
      final ui.Image frame = await boundary.toImage(pixelRatio: 2);
      final ByteData bytes = (await frame.toByteData())!;
      frame.dispose();
      return bytes.buffer.asUint8List();
    }))!;
  }

  testWidgets('a settled size is drawn as one image that looks the same', (
    tester,
  ) async {
    await pumpBackdrop(tester, const Size(400, 600));
    expect(backdrop, isNot(paints..drawImageRect()));
    final Uint8List drawnLive = await pixels(tester);

    await tester.pump(EScaffoldBackdrop.sizeSettleTime);

    expect(backdrop, paints..drawImageRect());
    expect(await pixels(tester), orderedEquals(drawnLive));
  });

  testWidgets('a changing size is drawn live until it holds still', (
    tester,
  ) async {
    await pumpBackdrop(tester, const Size(400, 600));
    await tester.pump(EScaffoldBackdrop.sizeSettleTime);

    for (final width in [420.0, 440.0, 460.0]) {
      tester.view.physicalSize = Size(width, 600) * 2;
      await tester.pump(EScaffoldBackdrop.sizeSettleTime ~/ 2);
      expect(backdrop, isNot(paints..drawImageRect()));
    }
    await tester.pump(EScaffoldBackdrop.sizeSettleTime);

    expect(backdrop, paints..drawImageRect());
  });
}
