import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final groups = [
    const EBarGroup<String>(
      label: 'Jan',
      bars: [
        EBar([
          EBarSegment(id: 'jan-a', value: 2, color: Colors.red),
          EBarSegment(id: 'jan-b', value: 6, color: Colors.blue),
        ]),
        EBar([EBarSegment(id: 'jan-c', value: 4, color: Colors.green)]),
      ],
    ),
    const EBarGroup<String>(
      label: 'Feb',
      bars: [
        EBar([EBarSegment(id: 'feb-a', value: 0, color: Colors.red)]),
      ],
    ),
  ];
  final layout = EBarGroupLayout<String>(
    size: const Size(236, 130),
    groups: groups,
    valueScale: EChartValueScale.nice(8),
  );

  test('segments stack bottom-up and side-by-side bars do not overlap', () {
    final segmentsById = {
      for (final placed in layout.placedSegments) placed.segment.id: placed,
    };
    final janA = segmentsById['jan-a']!.rect;
    final janB = segmentsById['jan-b']!.rect;
    final janC = segmentsById['jan-c']!.rect;

    expect(janA.bottom, layout.bottom);
    expect(janB.bottom, closeTo(janA.top, 0.001));
    expect(janB.top, closeTo(layout.yForValue(8), 0.001));
    expect(janC.left, greaterThan(janA.right));
    expect(janC.right, lessThan(layout.left + layout.groupWidth));
  });

  test('zero segments are not placed', () {
    expect(
      layout.placedSegments.map((placed) => placed.segment.id),
      isNot(contains('feb-a')),
    );
  });

  test('pointer above a bar focuses its top segment; between bars, none', () {
    final janB = layout.placedSegments
        .firstWhere((placed) => placed.segment.id == 'jan-b')
        .rect;
    final janA = layout.placedSegments
        .firstWhere((placed) => placed.segment.id == 'jan-a')
        .rect;

    expect(
      layout.segmentNear(Offset(janB.center.dx, layout.top))?.segment.id,
      'jan-b',
    );
    expect(layout.segmentNear(janA.center)?.segment.id, 'jan-a');
    expect(layout.segmentNear(Offset(layout.left + 1, janA.center.dy)), isNull);
  });

  testWidgets('tapping a segment reports its id, tapping again clears', (
    tester,
  ) async {
    final focusedIds = <String?>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: ETheme.material3Dark,
        home: Center(
          child: SizedBox(
            width: 236,
            height: 130,
            child: EBarGroupChart<String>(
              groups: groups,
              valueScale: EChartValueScale.nice(8),
              onFocusedSegmentChanged: focusedIds.add,
            ),
          ),
        ),
      ),
    );
    final chartTopLeft = tester.getTopLeft(find.byType(EBarGroupChart<String>));
    final janCCenter = layout.placedSegments
        .firstWhere((placed) => placed.segment.id == 'jan-c')
        .rect
        .center;

    await tester.tapAt(chartTopLeft + janCCenter);
    await tester.tapAt(chartTopLeft + janCCenter);

    expect(focusedIds, ['jan-c', null]);
  });
}
