import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dithered pixels average to the exact gradient and never step more than one level', () {
    const width = 64;
    const height = 1000;
    final pixels = DitheredGradientJob.renderPixels(
      DitheredGradientJob.of(
        const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF000000), Color(0xFF0A0A0A)],
        ),
        const Size(64, 1000),
      ),
    );

    for (final row in [100, 500, 900]) {
      final double exactRedLevel = 10 * (row + 0.5) / height;
      var rowTotal = 0;
      for (var column = 0; column < width; column++) {
        final int red = pixels[(row * width + column) * 4];
        expect((red - exactRedLevel).abs(), lessThan(1));
        rowTotal += red;
      }
      expect(rowTotal / width, closeTo(exactRedLevel, 0.4));
    }
  });

  test('radial gradients dither around their center', () {
    final pixels = DitheredGradientJob.renderPixels(
      DitheredGradientJob.of(
        const RadialGradient(colors: [Color(0xFF0A0A0A), Color(0xFF000000)]),
        const Size(100, 100),
      ),
    );

    final int centerRed = pixels[(50 * 100 + 50) * 4];
    final int cornerRed = pixels[(1 * 100 + 1) * 4];
    expect(centerRed, greaterThan(cornerRed));
  });

  test('translucent colors come out premultiplied', () {
    final pixels = DitheredGradientJob.renderPixels(
      DitheredGradientJob.of(
        const LinearGradient(colors: [Color(0x80FFFFFF), Color(0x80FFFFFF)]),
        const Size(8, 8),
      ),
    );

    expect(pixels[3], inInclusiveRange(127, 129));
    expect(pixels[0], inInclusiveRange(127, 129));
  });
}
