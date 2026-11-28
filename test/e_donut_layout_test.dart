import 'dart:math' as math;

import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const labelSize = Size(84, 36);

  /// Gap between two boxes: 0 or less when they touch or overlap.
  double gapBetween(Rect first, Rect second) {
    final double horizontalGap = math.max(
      second.left - first.right,
      first.left - second.right,
    );
    final double verticalGap = math.max(
      second.top - first.bottom,
      first.top - second.bottom,
    );
    return math.max(horizontalGap, verticalGap);
  }

  void expectLabelsApart(EDonutLayout layout, {double minGap = 10}) {
    final List<Rect> labelRects = layout.labelPlacements
        .whereType<EDonutLabelPlacement>()
        .map((placement) => placement.rect)
        .toList();
    for (var first = 0; first < labelRects.length; first++) {
      for (var second = first + 1; second < labelRects.length; second++) {
        expect(
          gapBetween(labelRects[first], labelRects[second]),
          greaterThanOrEqualTo(minGap - 0.001),
          reason: '${labelRects[first]} vs ${labelRects[second]}',
        );
      }
    }
  }

  EDonutLayout layoutFor(
    List<double> values, {
    Size size = const Size(420, 260),
  }) => EDonutLayout(
    size: size,
    values: values,
    labelSizes: List.filled(values.length, labelSize),
    thickness: 68,
    gapRadians: 0.02,
    minHoleRadius: 40,
  );

  test('small neighboring slices get labels at least 10px apart', () {
    // The cramped case: Faves 9%, Norms 24%, Ugly 63%, Deleted 3%.
    final EDonutLayout layout = layoutFor([9, 24, 63, 3]);
    expectLabelsApart(layout);
    final Rect chartBox = Offset.zero & layout.size;
    for (final placement
        in layout.labelPlacements.whereType<EDonutLabelPlacement>()) {
      expect(chartBox.inflate(0.001).contains(placement.rect.topLeft), isTrue);
      expect(
        chartBox.inflate(0.001).contains(placement.rect.bottomRight),
        isTrue,
      );
    }
  });

  test('many thin slices on one side still keep their gaps', () {
    expectLabelsApart(layoutFor([2, 2, 2, 2, 2, 90]));
  });

  test('two-slice and three-slice splits keep their gaps', () {
    expectLabelsApart(layoutFor([2, 45, 53]));
    expectLabelsApart(layoutFor([50, 50]));
  });

  test('the ring leaves the middle free', () {
    final EDonutLayout layout = layoutFor([2, 45, 53]);
    expect(layout.outerRadius - layout.ringThickness, greaterThanOrEqualTo(40));
    for (final placement
        in layout.labelPlacements.whereType<EDonutLabelPlacement>()) {
      if (!placement.isInsideRing) continue;
      final Rect rect = placement.rect;
      final double nearestX = layout.center.dx.clamp(rect.left, rect.right);
      final double nearestY = layout.center.dy.clamp(rect.top, rect.bottom);
      expect(
        (Offset(nearestX, nearestY) - layout.center).distance,
        greaterThanOrEqualTo(40),
      );
    }
  });

  test('outside labels stay off the ring', () {
    final EDonutLayout layout = layoutFor([2, 2, 2, 2, 2, 90]);
    for (final placement
        in layout.labelPlacements.whereType<EDonutLabelPlacement>()) {
      if (placement.isInsideRing) continue;
      final Rect rect = placement.rect;
      final Offset nearest = Offset(
        layout.center.dx.clamp(rect.left, rect.right),
        layout.center.dy.clamp(rect.top, rect.bottom),
      );
      expect(
        (nearest - layout.center).distance,
        greaterThanOrEqualTo(layout.outerRadius),
        reason: '$rect',
      );
    }
  });

  test(
    'a big slice keeps its label inside even where its middle fits badly',
    () {
      // Ugly (63%) is centered on the left, where a wide label would have to
      // stretch across the ring; lower down the slice it fits.
      final EDonutLayout layout = layoutFor([9, 24, 63, 3]);
      expect(layout.labelPlacements[2]!.isInsideRing, isTrue);
    },
  );

  test('outside labels sit near their slice, not across the chart', () {
    final EDonutLayout layout = layoutFor([9, 24, 63, 3]);
    for (var sliceIndex = 0; sliceIndex < 4; sliceIndex++) {
      final EDonutLabelPlacement placement =
          layout.labelPlacements[sliceIndex]!;
      if (placement.isInsideRing) continue;
      expect(
        (placement.leaderToLabel! - placement.leaderFromSlice!).distance,
        lessThan(60),
        reason: 'slice $sliceIndex leader',
      );
    }
  });

  test('labels above the ring move it down instead of shrinking it', () {
    final EDonutLayout layout = layoutFor([9, 24, 63, 3]);
    expect(layout.center.dy, greaterThan(layout.size.height / 2));
  });

  test('chip labels may overhang the ring, so mid-size slices keep theirs', () {
    // Viant's sources donut: Local 2%, Civitai 45%, DeviantArt 53%.
    final layout = EDonutLayout(
      size: const Size(420, 260),
      values: const [2, 45, 53],
      labelSizes: List.filled(3, const Size(86, 44)),
      thickness: 60,
      gapRadians: 0.02,
    );
    expect(layout.labelPlacements[1]!.isInsideRing, isTrue);
    expect(layout.labelPlacements[2]!.isInsideRing, isTrue);
    expect(layout.labelPlacements[0]!.isInsideRing, isFalse);
    expectLabelsApart(layout);
  });
}
