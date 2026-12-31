import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:ethan_ui/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A 1x1 PNG.
final Uint8List _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8Dw'
  'HwAFAAH/iZk9HQAAAABJRU5ErkJggg==',
);

void main() {
  testWidgets('pictures from memory and from a file are drawn', (tester) async {
    final folder = Directory.systemTemp.createTempSync('loaded_images');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/pixel.png')..writeAsBytesSync(_pixel);

    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            Image.memory(_pixel),
            DecoratedBox(
              decoration: BoxDecoration(
                image: DecorationImage(image: FileImage(file)),
              ),
              child: const SizedBox.square(dimension: 8),
            ),
          ],
        ),
      ),
    );
    await tester.loadImages(limit: const Duration(seconds: 5));

    final RawImage fromMemory = tester.widget(find.byType(RawImage));
    expect(fromMemory.image, isNotNull);
    expect(imageCache.pendingImageCount, 0);
  }, timeout: const Timeout(Duration(seconds: 30)));
}
