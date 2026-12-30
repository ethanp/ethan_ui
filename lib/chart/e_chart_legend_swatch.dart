import 'package:material_ui/material_ui.dart';

/// The color square beside a series' name in an `EChartLegend`.
class const EChartLegendSwatch(final Color color, {super.key})
    extends StatelessWidget {
  static const _side = 10.0;

  @override
  Widget build(BuildContext context) => Container(
    width: _side,
    height: _side,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(2),
    ),
  );
}
