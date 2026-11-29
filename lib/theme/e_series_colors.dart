import 'package:material_ui/material_ui.dart';

import 'e_colors.dart';

/// Colors for telling many chart series apart (cities, tickers, accounts),
/// ordered so the first few are the most distinct from one another.
///
/// These are identity colors, not chrome: a series has no "error" or
/// "success" meaning. Index a series by its position; past [all]'s length the
/// colors repeat.
abstract final class EChartSeriesColors() {
  static const _magenta = Color(0xFFE879F9);
  static const _warmGray = Color(0xFFA8A29E);

  static const all = [
    EColors.accentGlow,
    EColors.success,
    EColors.warning,
    EColors.pending,
    EColors.danger,
    EColors.mono,
    _magenta,
    _warmGray,
  ];

  /// The color for the series at [index], skipping any in [reserved].
  ///
  /// Reserve colors a chart gives a fixed meaning, so no series borrows it:
  /// gold for the current city, white for snow.
  static Color at(int index, {List<Color> reserved = const []}) {
    final available = all.where((color) => !reserved.contains(color)).toList();
    return available[index % available.length];
  }
}
