import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _chartSize = Size(400, 200);
const _axisWidth = 36.0;
const _scale = EChartValueScale(min: 0, max: 10, ticks: [0, 10]);

void main() {
  testWidgets('a dated chart repeats each value caption on the right', (
    tester,
  ) async {
    await _pumpChart(
      tester,
      EChart<String>(
        series: const [],
        valueScale: _scale,
        start: DateTime(2026),
        end: DateTime(2026, 2),
      ),
    );

    expect(
      _paintOf<EChart<String>>(tester),
      _paintsEachCaptionLeftAndRight(gap: 4),
    );
  });

  testWidgets('a category bar chart repeats each value caption on the right', (
    tester,
  ) async {
    await _pumpChart(
      tester,
      const EBarGroupChart<String>(groups: [], valueScale: _scale),
    );

    expect(
      _paintOf<EBarGroupChart<String>>(tester),
      _paintsEachCaptionLeftAndRight(gap: 6),
    );
  });
}

Future<void> _pumpChart(WidgetTester tester, Widget chart) => tester.pumpWidget(
  MaterialApp(
    home: Align(
      alignment: Alignment.topLeft,
      child: SizedBox.fromSize(size: _chartSize, child: chart),
    ),
  ),
);

RenderObject _paintOf<Chart extends Widget>(WidgetTester tester) =>
    tester.renderObject(
      find.descendant(
        of: find.byType(Chart),
        matching: find.byType(CustomPaint),
      ),
    );

PaintPattern _paintsEachCaptionLeftAndRight({required double gap}) {
  PaintPattern pattern = paints;
  for (final double tick in _scale.ticks) {
    final double captionWidth = _scale
        .caption(tick)
        .laidOutWidth(EChartAxis.tickLabel);
    for (final double captionX in [
      _axisWidth - gap - captionWidth,
      _chartSize.width - _axisWidth + gap,
    ]) {
      pattern = pattern
        ..something(
          (method, arguments) =>
              method == #drawParagraph &&
              ((arguments[1] as Offset).dx - captionX).abs() < 0.01,
        );
    }
  }
  return pattern;
}
