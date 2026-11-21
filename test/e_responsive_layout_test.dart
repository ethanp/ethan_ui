import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('EWidthClass', () {
    test('classes phone widths at 600 and 1100', () {
      expect(EWidthClass.forWidth(430), EWidthClass.compact);
      expect(EWidthClass.forWidth(600), EWidthClass.medium);
      expect(EWidthClass.forWidth(1099), EWidthClass.medium);
      expect(EWidthClass.forWidth(1100), EWidthClass.wide);
    });

    test('a macOS window is judged at its larger type', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      expect(EWidthClass.forWidth(700), EWidthClass.compact);
      expect(EWidthClass.forWidth(750), EWidthClass.medium);
      expect(EWidthClass.forWidth(1375), EWidthClass.wide);
    });
  });

  group('ESplitPanes', () {
    Future<void> pumpSplit(
      WidgetTester tester, {
      required double width,
      required ESplitPanesKind kind,
    }) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(Size(width, 800));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ESplitPanes(
              kind: kind,
              left: const Text('left pane'),
              right: const Text('right pane'),
            ),
          ),
        ),
      );
    }

    testWidgets('browse shows only the left pane when narrow', (tester) async {
      await pumpSplit(tester, width: 600, kind: ESplitPanesKind.browse);
      expect(find.text('left pane'), findsOneWidget);
      expect(find.text('right pane'), findsNothing);
    });

    testWidgets('columns stack both panes when narrow', (tester) async {
      await pumpSplit(tester, width: 600, kind: ESplitPanesKind.columns);
      expect(
        tester.getTopLeft(find.text('right pane')).dy,
        greaterThan(tester.getTopLeft(find.text('left pane')).dy),
      );
    });

    testWidgets('wide puts the panes side by side', (tester) async {
      await pumpSplit(tester, width: 1400, kind: ESplitPanesKind.columns);
      expect(
        tester.getTopLeft(find.text('right pane')).dx,
        greaterThan(tester.getTopLeft(find.text('left pane')).dx),
      );
      expect(
        tester.getTopLeft(find.text('right pane')).dy,
        tester.getTopLeft(find.text('left pane')).dy,
      );
    });
  });

  testWidgets('switches and slider values share the right edge', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.235)),
          child: Scaffold(
            body: ELabeledControlTable(
              sections: [
                ELabeledControlSection(
                  title: 'You',
                  rows: [
                    ELabeledControlRow.toggle(
                      label: 'Married filing jointly',
                      value: false,
                      onChanged: (_) {},
                    ),
                    ELabeledControlRow.slider(
                      label: 'Retire at',
                      slider: Slider(value: 0.5, onChanged: (_) {}),
                      valueText: '44',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getTopRight(find.byType(Switch)).dx,
      closeTo(tester.getTopRight(find.text('44')).dx, 1),
    );
    expect(
      tester.getSize(find.byType(Slider)).width,
      greaterThan(tester.getSize(find.byType(ELabeledControlTable)).width - 2),
    );
  });
}
