import 'package:ethan_utils/ethan_utils.dart';

/// How tall a value is on a chart: nice ticks, clock-minute ticks, minute-total
/// ticks, or a fixed range.
class const EChartValueScale({
  required final double min,
  required final double max,
  required final List<double> ticks,
  final String tickSuffix = '',
}) {
  /// Builds a scale from 0 snapped to 1 / 2 / 5 × 10^n ticks that covers
  /// [dataMax] in about [targetTickCount] steps.
  ///
  /// When [dataMax] is ≤ 0, uses [fallbackMax] instead.
  ///
  /// When [labelHeadroomInSteps] is above 0 and [dataMax] lands within that
  /// many tick steps of the top tick, [max] extends that far above the top
  /// tick (which stays the last entry of [ticks]) so a label drawn above the
  /// peak has room. Without it, [max] is the top tick.
  factory nice(
    double dataMax, {
    int targetTickCount = 4,
    double fallbackMax = 1,
    double labelHeadroomInSteps = 0,
    String tickSuffix = '',
  }) {
    final positiveMax = dataMax > 0 ? dataMax : fallbackMax;
    final step = (positiveMax / targetTickCount).niceNumber(round: true);
    final niceMax = (positiveMax / step).ceil() * step;
    final ticks = <double>[];
    for (var tick = 0.0; tick <= niceMax + step * 0.001; tick += step) {
      ticks.add(tick);
    }
    final headroom = step * labelHeadroomInSteps;
    final hasRoomForPeakLabel = positiveMax < niceMax - headroom;
    return EChartValueScale(
      min: 0,
      max: hasRoomForPeakLabel ? niceMax : niceMax + headroom,
      ticks: ticks,
      tickSuffix: tickSuffix,
    );
  }

  static const clockMinuteSteps = <int>[1, 2, 5, 10, 15, 20, 30, 60, 90, 120];

  factory clockMinutes(double peak, {int targetTickCount = 4}) {
    final positiveMax = peak > 0 ? peak : 1.0;
    final rawStep = positiveMax / targetTickCount;
    var step = clockMinuteSteps.last;
    for (final candidate in clockMinuteSteps) {
      if (candidate >= rawStep) {
        step = candidate;
        break;
      }
    }
    return EChartValueScale._minuteStepsCovering(positiveMax, step);
  }

  /// Steps by 30, 45, or 60 minutes — the smallest that covers [peakMinutes]
  /// in at most [maxIntervalCount] gridline intervals — then by whole hours.
  factory minuteTotals(double peakMinutes, {int maxIntervalCount = 5}) {
    final positiveMax = peakMinutes > 0 ? peakMinutes : 1.0;
    return EChartValueScale._minuteStepsCovering(
      positiveMax,
      _minuteTotalStep(positiveMax, maxIntervalCount),
    );
  }

  factory _minuteStepsCovering(double positiveMax, int step) {
    final niceMax = (positiveMax / step).ceil() * step;
    return EChartValueScale(
      min: 0,
      max: niceMax.toDouble(),
      ticks: [
        for (var minute = 0; minute <= niceMax; minute += step)
          minute.toDouble(),
      ],
    );
  }

  static int _minuteTotalStep(double peakMinutes, int maxIntervalCount) {
    for (final candidate in const [30, 45, 60]) {
      if ((peakMinutes / candidate).ceil() <= maxIntervalCount) {
        return candidate;
      }
    }
    return (peakMinutes / (60 * maxIntervalCount)).ceil() * 60;
  }

  factory fixed({
    required double min,
    required double max,
    required List<double> ticks,
    String tickSuffix = '',
  }) {
    return EChartValueScale(
      min: min,
      max: max,
      ticks: ticks,
      tickSuffix: tickSuffix,
    );
  }

  double fractionFromBottom(double value) {
    final span = max - min;
    if (span == 0) return 0.5;
    return ((value - min) / span).clamp(0.0, 1.0);
  }

  String caption(double value) {
    final number = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
    return '$number$tickSuffix';
  }

  @override
  bool operator ==(Object other) =>
      other is EChartValueScale &&
      other.min == min &&
      other.max == max &&
      other.tickSuffix == tickSuffix &&
      _sameTicks(other.ticks, ticks);

  @override
  int get hashCode => Object.hash(min, max, tickSuffix, Object.hashAll(ticks));

  static bool _sameTicks(List<double> left, List<double> right) {
    if (identical(left, right)) return true;
    if (left.length != right.length) return false;
    for (var tickIndex = 0; tickIndex < left.length; tickIndex++) {
      if (left[tickIndex] != right[tickIndex]) return false;
    }
    return true;
  }
}
