import 'dart:math' as math;

/// Spreads a chart's dates unevenly so the stretch around [date] gets the room
/// and dates far from it are squeezed together: logarithmic in the distance
/// from [date], on either side of it.
///
/// A date [nearSpan] away sits at ln 2 of the way out; a date ten times
/// [nearSpan] away at only ln 11. Pass it to a plot to bring the dates the
/// reader cares about (now) close up while still showing the far ones.
class const EChartDateFocus({
  required final DateTime date,
  final Duration nearSpan = const Duration(days: 1),
}) {
  /// Signed, unitless distance of [moment] from [date]; negative before it.
  double warpedDistanceTo(DateTime moment) {
    final double seconds = moment.difference(date).inSeconds.toDouble();
    return seconds.sign * math.log(1 + seconds.abs() / nearSpan.inSeconds);
  }

  /// The date whose [warpedDistanceTo] is [warpedDistance].
  DateTime dateAtWarpedDistance(double warpedDistance) {
    final double seconds =
        warpedDistance.sign *
        (math.exp(warpedDistance.abs()) - 1) *
        nearSpan.inSeconds;
    return date.add(Duration(seconds: seconds.round()));
  }

  /// The focus [fraction] (0 to 1) of the way from this one to [target]:
  /// its date and its near span each move in a straight line.
  EChartDateFocus movedToward(EChartDateFocus target, double fraction) {
    return EChartDateFocus(
      date: DateTime.fromMicrosecondsSinceEpoch(
        (date.microsecondsSinceEpoch +
                (target.date.microsecondsSinceEpoch -
                        date.microsecondsSinceEpoch) *
                    fraction)
            .round(),
      ),
      nearSpan: Duration(
        microseconds:
            (nearSpan.inMicroseconds +
                    (target.nearSpan.inMicroseconds - nearSpan.inMicroseconds) *
                        fraction)
                .round(),
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is EChartDateFocus &&
      other.date == date &&
      other.nearSpan == nearSpan;

  @override
  int get hashCode => Object.hash(date, nearSpan);
}
