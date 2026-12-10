import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'a gradient with more colors than the shader holds still paints',
    (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 50,
            height: 50,
            child: EDitheredGradient(
              gradient: LinearGradient(
                colors: [
                  for (var level = 0; level < 9; level++)
                    Color(0xFF000000 + level * 0x111111),
                ],
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    },
  );

  test('linear gradient is described in the rect\'s own pixels', () {
    final uniforms = DitheredGradientUniforms.of(
      const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF000000), Color(0xFF0A0A0A)],
      ),
      const Size(64, 1000),
    );

    expect(uniforms.isRadial, isFalse);
    expect([uniforms.startX, uniforms.startY], [32, 0]);
    expect([uniforms.endX, uniforms.endY], [32, 1000]);
  });

  test(
    'radial gradient grows from its center by a fraction of the short side',
    () {
      final uniforms = DitheredGradientUniforms.of(
        const RadialGradient(
          radius: 0.5,
          colors: [Color(0xFF0A0A0A), Color(0xFF000000)],
        ),
        const Size(100, 200),
      );

      expect(uniforms.isRadial, isTrue);
      expect([uniforms.startX, uniforms.startY], [50, 100]);
      expect(uniforms.radius, 50);
    },
  );

  test('colors and stops are padded by repeating the last color', () {
    final uniforms = DitheredGradientUniforms.of(
      const LinearGradient(colors: [Color(0xFF000000), Color(0xFFFFFFFF)]),
      const Size(8, 8),
    );

    expect(uniforms.colors, hasLength(DitheredGradientUniforms.maxColors));
    expect(uniforms.colors.last, const Color(0xFFFFFFFF));
    expect(uniforms.stops, [0.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]);
  });

  test('explicit stops are kept', () {
    final uniforms = DitheredGradientUniforms.of(
      const LinearGradient(
        colors: [Color(0xFF111111), Color(0xFF222222), Color(0xFF333333)],
        stops: [0.0, 0.42, 1.0],
      ),
      const Size(8, 8),
    );

    expect(uniforms.stops, [0.0, 0.42, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]);
  });

  test('more colors than the shader holds are rejected', () {
    expect(
      () => DitheredGradientUniforms.of(
        LinearGradient(
          colors: [
            for (var level = 0; level < 9; level++)
              Color(0xFF000000 + level * 0x111111),
          ],
        ),
        const Size(8, 8),
      ),
      throwsArgumentError,
    );
  });

  test('sweep gradients are rejected', () {
    expect(
      () => DitheredGradientUniforms.of(
        const SweepGradient(colors: [Color(0xFF000000), Color(0xFFFFFFFF)]),
        const Size(8, 8),
      ),
      throwsArgumentError,
    );
  });
}
