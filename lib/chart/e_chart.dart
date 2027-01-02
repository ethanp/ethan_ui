import 'package:material_ui/material_ui.dart';

import 'e_chart_annotation.dart';
import 'e_chart_bars_paint.dart';
import 'e_chart_chrome.dart';
import 'e_chart_date_focus.dart';
import 'e_chart_hit_test.dart';
import 'e_chart_lines_paint.dart';
import 'e_chart_plot.dart';
import 'e_chart_selected_point.dart';
import 'e_chart_series.dart';
import 'e_chart_value_scale.dart';

/// A dated value chart: series, optional annotations, tap and hover.
///
/// The value axis is drawn on both sides, each [leftPadding] wide, so recent
/// values on the right can be read off the nearer one.
class const EChart<T extends Object>({
  super.key,
  required final List<EChartSeries<T>> series,
  required final EChartValueScale valueScale,
  required final DateTime start,
  required final DateTime end,
  final List<EChartAnnotation> annotations = const [],
  final EChartSelectedPoint<T>? selectedPoint,
  final void Function(EChartSelectedPoint<T>? point)? onPointSelected,
  final void Function(EChartSelectedPoint<T>? point)? onHoveredPoint,

  /// Called at every tap and along every sideways drag, with the plot the
  /// chart is drawn on, so a host can look up what it marked there. Vertical
  /// drags still scroll the page. Null leaves sideways drags to the page too.
  final void Function(Offset local, EChartPlot plot)? onPlotScrubbed,
  final double leftPadding = 36,
  final double topPadding = 8,
  final double bottomPadding = 22,
  final bool paintsValueTicks = true,

  /// False for a sparkline: the series alone, with no grid, edges or captions.
  final bool paintsAxes = true,
  final EChartDateFocus? dateFocus,
}) extends StatefulWidget {
  @override
  State<EChart<T>> createState() => _EChartState<T>();
}

class _EChartState<T extends Object>() extends State<EChart<T>> {
  EChartSelectedPoint<T>? _hoveredPoint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final plot = EChartPlot(
          size: Size(constraints.maxWidth, constraints.maxHeight),
          start: widget.start,
          end: widget.end,
          valueScale: widget.valueScale,
          leftPadding: widget.leftPadding,
          topPadding: widget.topPadding,
          bottomPadding: widget.bottomPadding,
          dateFocus: widget.dateFocus,
        );
        final scrub = widget.onPlotScrubbed;
        return MouseRegion(
          onHover: (event) => _hover(event.localPosition, plot),
          onExit: (_) {
            if (_hoveredPoint == null) return;
            setState(() => _hoveredPoint = null);
            widget.onHoveredPoint?.call(null);
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) => _select(details.localPosition, plot),
            onHorizontalDragStart: scrub == null
                ? null
                : (details) => scrub(details.localPosition, plot),
            onHorizontalDragUpdate: scrub == null
                ? null
                : (details) => scrub(details.localPosition, plot),
            child: CustomPaint(
              size: Size(constraints.maxWidth, constraints.maxHeight),
              painter: _EChartPainter<T>(
                plot: plot,
                series: widget.series,
                annotations: widget.annotations,
                selectedPoint: widget.selectedPoint,
                hoveredPoint: _hoveredPoint,
                paintsValueTicks: widget.paintsValueTicks,
                paintsAxes: widget.paintsAxes,
              ),
            ),
          ),
        );
      },
    );
  }

  void _hover(Offset local, EChartPlot plot) {
    final hovered = EChartHitTest(
      plot: plot,
      series: widget.series,
    ).nearestPoint(local);
    if (hovered == _hoveredPoint) return;
    setState(() => _hoveredPoint = hovered);
    widget.onHoveredPoint?.call(hovered);
  }

  void _select(Offset local, EChartPlot plot) {
    final selected = EChartHitTest(
      plot: plot,
      series: widget.series,
    ).nearestPoint(local);
    widget.onPointSelected?.call(selected);
    widget.onPlotScrubbed?.call(local, plot);
  }
}

class _EChartPainter<T extends Object>({
  required final EChartPlot plot,
  required final List<EChartSeries<T>> series,
  required final List<EChartAnnotation> annotations,
  required final EChartSelectedPoint<T>? selectedPoint,
  required final EChartSelectedPoint<T>? hoveredPoint,
  required final bool paintsValueTicks,
  required final bool paintsAxes,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    if (paintsAxes) {
      EChartChrome(plot, paintsValueTicks: paintsValueTicks).paint(canvas);
    }
    EChartBarsPaint(
      plot: plot,
      series: series,
      selectedPoint: selectedPoint ?? hoveredPoint,
    ).paint(canvas);
    EChartLinesPaint(
      plot: plot,
      series: series,
      selectedPoint: selectedPoint ?? hoveredPoint,
    ).paint(canvas);
    for (final annotation in annotations) {
      annotation.paint(canvas, plot);
    }
  }

  @override
  bool shouldRepaint(covariant _EChartPainter<T> oldDelegate) {
    return plot.start != oldDelegate.plot.start ||
        plot.end != oldDelegate.plot.end ||
        plot.valueScale != oldDelegate.plot.valueScale ||
        plot.width != oldDelegate.plot.width ||
        plot.height != oldDelegate.plot.height ||
        !identical(series, oldDelegate.series) ||
        !identical(annotations, oldDelegate.annotations) ||
        selectedPoint != oldDelegate.selectedPoint ||
        hoveredPoint != oldDelegate.hoveredPoint ||
        paintsValueTicks != oldDelegate.paintsValueTicks ||
        paintsAxes != oldDelegate.paintsAxes;
  }
}
