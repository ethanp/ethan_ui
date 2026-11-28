import 'dart:math' as math;

import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter/painting.dart';

/// Where one slice's label goes: on its slice inside the ring, or just
/// outside the ring by its slice with a leader line back to it.
class const EDonutLabelPlacement({
  required final Rect rect,
  required final bool isInsideRing,
  final Offset? leaderFromSlice,
  final Offset? leaderToLabel,
}) {
  EDonutLabelPlacement shiftedBy(Offset offset) => EDonutLabelPlacement(
    rect: rect.shift(offset),
    isInsideRing: isInsideRing,
    leaderFromSlice: leaderFromSlice == null ? null : leaderFromSlice! + offset,
    leaderToLabel: leaderToLabel == null ? null : leaderToLabel! + offset,
  );
}

/// Geometry of an [EDonut]: ring size and position, slice angles, and label
/// boxes at least [minLabelGap] apart.
///
/// - Inside: a label sits on its slice when some spot in the slice fits it
///   across the ring band with [minLabelGap] to the slice's edges. Labels
///   are drawn on a soft halo, so one may overhang the band: a little past
///   the outer edge ([_maxOverhangPerSide]) and further into the empty hole
///   ([_holeShareLabelsMayUse]). Of the spots that fit, the one nearest the
///   slice's middle wins, so a big slice keeps its label even where its
///   middle is a bad fit. Two inside labels closer than [minLabelGap] (the
///   overhang can bring them together) send the smaller slice's outside.
/// - Outside: every other label starts just beyond its slice, growing away
///   from the ring, then labels closer than [minLabelGap] are nudged apart
///   and any label touching the ring is pushed off it.
/// - The ring and the outside labels are centered in the box together, so
///   labels above a slice move the ring down. The ring shrinks only when the
///   whole group does not fit, and its thickness never eats into
///   [minHoleRadius], which keeps the middle free for a total.
class EDonutLayout({
  required final Size size,
  required final List<double> values,

  /// Laid-out label size per slice; null for a slice without a label.
  required final List<Size?> labelSizes,
  required final double thickness,
  required final double gapRadians,
  final double minLabelGap = 10,
  final double minHoleRadius = 0,
}) {
  static const _labelOffsetFromRing = 8.0;
  static const _ringClearance = 4.0;
  static const _minRingThickness = 8.0;
  static const _radiusShrinkFactor = 0.94;
  static const _nudgePasses = 80;
  static const _candidateAnglesPerSlice = 48;

  /// How far a label may stick out past the ring's outer edge: a quarter of
  /// the band, never less than 12px.
  static double _maxOverhangPerSide(double ringThickness) =>
      math.max(12.0, ringThickness * 0.25);

  /// Share of the empty hole (beyond [minHoleRadius]) a label on the ring may
  /// reach into. Labels overhang inward more than outward because the hole
  /// is empty, while past the outer edge sit other labels and the card.
  static const _holeShareLabelsMayUse = 0.85;

  late final double total = values.fold(0.0, (sum, value) => sum + value);
  late final List<double> sweeps = values.mapL(
    (value) => total <= 0 ? 0.0 : value / total * math.pi * 2,
  );
  late final List<double> startAngles = _startAngles();
  late final _SettledDonut _settled = _settle();
  late final Offset center = _settled.center;
  late final double outerRadius = _settled.outerRadius;
  late final double ringThickness = _ringThicknessAt(outerRadius);
  late final double midRadius = outerRadius - ringThickness / 2;
  late final List<EDonutLabelPlacement?> labelPlacements = _settled.placements;

  double midAngle(int sliceIndex) =>
      startAngles[sliceIndex] + sweeps[sliceIndex] / 2;

  List<double> _startAngles() {
    var startAngle = -math.pi / 2;
    final List<double> starts = [];
    for (final sweep in sweeps) {
      starts.add(startAngle);
      startAngle += sweep;
    }
    return starts;
  }

  double _ringThicknessAt(double radius) =>
      math.max(_minRingThickness, math.min(thickness, radius - minHoleRadius));

  /// Tries the largest ring first and shrinks until ring plus labels fit
  /// the box, then centers that group in the box.
  _SettledDonut _settle() {
    final double smallestRadius = minHoleRadius + _minRingThickness;
    var radius = math.min(size.width, size.height) / 2;
    while (true) {
      final List<EDonutLabelPlacement?> placementsAroundOrigin =
          _placeLabelsAroundOrigin(radius);
      final Rect contentBounds = placementsAroundOrigin
          .whereType<EDonutLabelPlacement>()
          .fold(
            Rect.fromCircle(center: Offset.zero, radius: radius),
            (bounds, placement) => bounds.expandToInclude(placement.rect),
          );
      final bool fits =
          contentBounds.width <= size.width + 0.001 &&
          contentBounds.height <= size.height + 0.001;
      if (fits || radius <= smallestRadius) {
        final Offset shiftToBox =
            Offset(size.width / 2, size.height / 2) - contentBounds.center;
        return _SettledDonut(
          center: shiftToBox,
          outerRadius: radius,
          placements: placementsAroundOrigin.mapL(
            (placement) => placement?.shiftedBy(shiftToBox),
          ),
        );
      }
      radius = math.max(smallestRadius, radius * _radiusShrinkFactor);
    }
  }

  /// Label placements for a ring of [radius] centered on the origin.
  List<EDonutLabelPlacement?> _placeLabelsAroundOrigin(double radius) {
    final double ringAtRadius = _ringThicknessAt(radius);
    final double sliceMidRadius = radius - ringAtRadius / 2;
    final List<EDonutLabelPlacement?> placements = List.filled(
      values.length,
      null,
    );
    final List<int> outsideIndexes = [];
    final List<int> insideIndexes = [];
    for (var sliceIndex = 0; sliceIndex < values.length; sliceIndex++) {
      final Size? labelSize = labelSizes[sliceIndex];
      if (labelSize == null || values[sliceIndex] <= 0) continue;
      final Offset? insideCenter = _bestInsideCenter(
        sliceIndex,
        radius: radius,
        ringAtRadius: ringAtRadius,
        sliceMidRadius: sliceMidRadius,
      );
      if (insideCenter == null) {
        outsideIndexes.add(sliceIndex);
        continue;
      }
      insideIndexes.add(sliceIndex);
      placements[sliceIndex] = EDonutLabelPlacement(
        rect: Rect.fromCenter(
          center: insideCenter,
          width: labelSize.width,
          height: labelSize.height,
        ),
        isInsideRing: true,
      );
    }
    _sendCrowdedInsideLabelsOutside(insideIndexes, outsideIndexes, placements);
    final List<Rect> insideRects = insideIndexes.mapL(
      (sliceIndex) => placements[sliceIndex]!.rect,
    );
    final List<Rect> outsideRects = outsideIndexes.mapL(
      (sliceIndex) => _rectGrowingAwayFromRing(sliceIndex, radius),
    );
    _nudgeApart(outsideRects, radius, insideRects: insideRects);
    for (var row = 0; row < outsideIndexes.length; row++) {
      final int sliceIndex = outsideIndexes[row];
      final Offset sliceEdge = _direction(midAngle(sliceIndex)) * (radius + 2);
      placements[sliceIndex] = EDonutLabelPlacement(
        rect: outsideRects[row],
        isInsideRing: false,
        leaderFromSlice: sliceEdge,
        leaderToLabel: _nearestPointOn(outsideRects[row].inflate(3), sliceEdge),
      );
    }
    return placements;
  }

  /// Biggest slices keep their spot: walking from largest to smallest, a
  /// label within [minLabelGap] of one already kept moves outside.
  void _sendCrowdedInsideLabelsOutside(
    List<int> insideIndexes,
    List<int> outsideIndexes,
    List<EDonutLabelPlacement?> placements,
  ) {
    insideIndexes.sort((left, right) => values[right].compareTo(values[left]));
    final List<int> keptIndexes = [];
    for (final sliceIndex in insideIndexes) {
      final Rect rect = placements[sliceIndex]!.rect;
      final bool crowded = keptIndexes.any(
        (keptIndex) =>
            _separation(placements[keptIndex]!.rect, rect) != Offset.zero,
      );
      if (!crowded) {
        keptIndexes.add(sliceIndex);
        continue;
      }
      placements[sliceIndex] = null;
      outsideIndexes.add(sliceIndex);
    }
    insideIndexes
      ..clear()
      ..addAll(keptIndexes);
  }

  /// Where on its slice the label sits: the angle nearest the slice's
  /// middle where it fits, or null when none does.
  ///
  /// At each angle the label box, turned to that angle, has a depth across
  /// the ring. It may stick out past the ring's outer edge by
  /// [_maxOverhangPerSide], and inward into the empty hole by up to
  /// [_holeShareLabelsMayUse] of the hole (never into [minHoleRadius]); its
  /// center slides inward from the ring's middle as far as that needs. It
  /// must also leave [minLabelGap] of arc to each slice edge, measured where
  /// it sits.
  Offset? _bestInsideCenter(
    int sliceIndex, {
    required double radius,
    required double ringAtRadius,
    required double sliceMidRadius,
  }) {
    final Size labelSize = labelSizes[sliceIndex]!;
    final double sliceStart = startAngles[sliceIndex] + gapRadians / 2;
    final double sliceEnd =
        startAngles[sliceIndex] + sweeps[sliceIndex] - gapRadians / 2;
    if (sliceEnd <= sliceStart) return null;
    final double holeRadius = radius - ringAtRadius;
    final double outermostEdge = radius + _maxOverhangPerSide(ringAtRadius);
    final double innermostEdge =
        minHoleRadius +
        (holeRadius - minHoleRadius) * (1 - _holeShareLabelsMayUse);
    final double middle = midAngle(sliceIndex);
    double? bestAngle;
    var bestCenterRadius = sliceMidRadius;
    for (var step = 0; step <= _candidateAnglesPerSlice; step++) {
      final double angle =
          sliceStart +
          (sliceEnd - sliceStart) * step / _candidateAnglesPerSlice;
      final double cosine = math.cos(angle).abs();
      final double sine = math.sin(angle).abs();
      final double halfDepth =
          (labelSize.width * cosine + labelSize.height * sine) / 2;
      final double lowestCenterRadius = innermostEdge + halfDepth;
      final double highestCenterRadius = outermostEdge - halfDepth;
      if (lowestCenterRadius > highestCenterRadius) continue;
      final double centerRadius = sliceMidRadius.clamp(
        lowestCenterRadius,
        highestCenterRadius,
      );
      final double alongArc =
          labelSize.width * sine + labelSize.height * cosine;
      final double neededArcEachSide = alongArc / 2 + minLabelGap / 2;
      final Rect labelRect = Rect.fromCenter(
        center: _direction(angle) * centerRadius,
        width: labelSize.width,
        height: labelSize.height,
      );
      final bool fits =
          _nearestPointOn(labelRect, Offset.zero).distance >= minHoleRadius &&
          (angle - sliceStart) * centerRadius >= neededArcEachSide &&
          (sliceEnd - angle) * centerRadius >= neededArcEachSide;
      if (!fits) continue;
      if (bestAngle == null ||
          (angle - middle).abs() < (bestAngle - middle).abs()) {
        bestAngle = angle;
        bestCenterRadius = centerRadius;
      }
    }
    if (bestAngle == null) return null;
    return _direction(bestAngle) * bestCenterRadius;
  }

  /// Just beyond the slice's middle, growing away from the ring: leftward on
  /// the left half, upward on the top half, centered where the ring is
  /// vertical or horizontal.
  Rect _rectGrowingAwayFromRing(int sliceIndex, double radius) {
    final Size labelSize = labelSizes[sliceIndex]!;
    final Offset direction = _direction(midAngle(sliceIndex));
    final Offset anchor = direction * (radius + _labelOffsetFromRing);
    return Rect.fromLTWH(
      anchor.dx - labelSize.width * (1 - direction.dx) / 2,
      anchor.dy - labelSize.height * (1 - direction.dy) / 2,
      labelSize.width,
      labelSize.height,
    );
  }

  /// Moves [rects] in place until every pair is [minLabelGap] apart, each is
  /// [minLabelGap] from every one of the fixed [insideRects], and none
  /// touches the ring of [radius]. Two outside labels split the smaller of
  /// the horizontal or vertical shift that separates them; an outside label
  /// too near an inside one takes the whole shift.
  void _nudgeApart(
    List<Rect> rects,
    double radius, {
    required List<Rect> insideRects,
  }) {
    for (var pass = 0; pass < _nudgePasses; pass++) {
      var anyMoved = false;
      for (var row = 0; row < rects.length; row++) {
        for (final insideRect in insideRects) {
          final Offset separation = _separation(insideRect, rects[row]);
          if (separation == Offset.zero) continue;
          rects[row] = rects[row].shift(separation);
          anyMoved = true;
        }
      }
      for (var first = 0; first < rects.length; first++) {
        for (var second = first + 1; second < rects.length; second++) {
          final Offset separation = _separation(rects[first], rects[second]);
          if (separation == Offset.zero) continue;
          rects[first] = rects[first].shift(-separation / 2);
          rects[second] = rects[second].shift(separation / 2);
          anyMoved = true;
        }
      }
      for (var row = 0; row < rects.length; row++) {
        final Offset pushOffRing = _pushOffRing(rects[row], radius);
        if (pushOffRing == Offset.zero) continue;
        rects[row] = rects[row].shift(pushOffRing);
        anyMoved = true;
      }
      if (!anyMoved) return;
    }
  }

  /// How far [second] must move away from [first] (half each when split)
  /// for [minLabelGap] between them; zero when already that far apart.
  Offset _separation(Rect first, Rect second) {
    final double horizontalShortfall =
        minLabelGap -
        math.max(second.left - first.right, first.left - second.right);
    final double verticalShortfall =
        minLabelGap -
        math.max(second.top - first.bottom, first.top - second.bottom);
    if (horizontalShortfall <= 0 || verticalShortfall <= 0) {
      return Offset.zero;
    }
    if (verticalShortfall <= horizontalShortfall) {
      final double direction = second.center.dy >= first.center.dy ? 1 : -1;
      return Offset(0, (verticalShortfall + 0.01) * direction);
    }
    final double direction = second.center.dx >= first.center.dx ? 1 : -1;
    return Offset((horizontalShortfall + 0.01) * direction, 0);
  }

  Offset _pushOffRing(Rect rect, double radius) {
    final Offset nearest = _nearestPointOn(rect, Offset.zero);
    final double clearRadius = radius + _ringClearance;
    final double distance = nearest.distance;
    if (distance >= clearRadius) return Offset.zero;
    final Offset outward = rect.center.distance == 0
        ? const Offset(0, -1)
        : rect.center / rect.center.distance;
    return outward * (clearRadius - distance + 0.01);
  }

  Offset _nearestPointOn(Rect rect, Offset point) => Offset(
    point.dx.clamp(rect.left, rect.right),
    point.dy.clamp(rect.top, rect.bottom),
  );

  Offset _direction(double angle) => Offset(math.cos(angle), math.sin(angle));
}

class const _SettledDonut({
  required final Offset center,
  required final double outerRadius,
  required final List<EDonutLabelPlacement?> placements,
});
