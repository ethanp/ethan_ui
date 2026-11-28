import 'dart:async';

import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class const EHistoryDateScrubberDay({
  /// Drives month ticks and haptics. Null when the row has no date for the
  /// current sort (for example a never-viewed item); no tick is drawn there.
  required final DateTime? date,

  /// Bubble text. When null the bubble shows [date] as `MMM d` / `yyyy · EEE`
  /// instead. Viant passes the same short caption its tiles show ("3d ago").
  final String? label,
  required final int itemCount,
}) {
  double get approximateExtentWeight => 0.6 + itemCount;
}

/// Right-edge date scrubber for a vertically scrolling history list: drag to
/// jump to a date, with a date bubble and month/year ticks. Either edge
/// accepts a scrub, and the thumb moves to the edge last used. [scrollController]
/// must be the controller of the list in [child], and [days] must follow that
/// list's order. Renders only [child] when there are fewer than 2 days.
class const EHistoryDateScrubber({
  required final List<EHistoryDateScrubberDay> days,
  required final ScrollController scrollController,
  required final Widget child,

  /// Space left clear below the track, for a bottom bar the list scrolls
  /// under. Defaults to the safe-area inset plus a tab bar's height.
  final double? trackBottomInset,
}) extends StatefulWidget {
  @override
  State<EHistoryDateScrubber> createState() => _EHistoryDateScrubberState();
}

enum _ScrubberEdge() {
  left,
  right,
}

class _EHistoryDateScrubberState() extends State<EHistoryDateScrubber> {
  static const double _hitStripWidth = 16;
  static const double _trackTopInset = 8;
  static const Duration _idleBeforeHide = Duration(milliseconds: 1100);

  Timer? _hideTimer;
  bool _isActive = false;
  bool _isDragging = false;
  double _fraction = 0;
  int _lastHapticMonthKey = -1;
  _ScrubberEdge _edge = _ScrubberEdge.left;

  late List<double> _dayStartFractions = _computeDayStartFractions();

  @override
  void initState() {
    super.initState();
    widget.scrollController.addListener(_followScroll);
  }

  @override
  void didUpdateWidget(EHistoryDateScrubber oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController.removeListener(_followScroll);
      widget.scrollController.addListener(_followScroll);
    }
    _dayStartFractions = _computeDayStartFractions();
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_followScroll);
    _hideTimer?.cancel();
    super.dispose();
  }

  List<double> _computeDayStartFractions() {
    final double totalWeight = widget.days.fold(
      0.0,
      (sum, day) => sum + day.approximateExtentWeight,
    );
    final List<double> startFractions = [];
    double weightBefore = 0;
    for (final EHistoryDateScrubberDay day in widget.days) {
      startFractions.add(totalWeight == 0 ? 0 : weightBefore / totalWeight);
      weightBefore += day.approximateExtentWeight;
    }
    return startFractions;
  }

  int _dayIndexAt(double fraction) {
    var low = 0;
    var high = _dayStartFractions.length - 1;
    while (low < high) {
      final int middle = (low + high + 1) ~/ 2;
      if (_dayStartFractions[middle] <= fraction) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    return low;
  }

  void _followScroll() {
    if (_isDragging || !widget.scrollController.hasClients) return;
    final ScrollPosition position = widget.scrollController.position;
    if (position.maxScrollExtent <= 0) return;
    setState(() {
      _fraction = (position.pixels / position.maxScrollExtent).clamp(0.0, 1.0);
      _isActive = true;
    });
    _hideTimer?.cancel();
    _hideTimer = Timer(_idleBeforeHide, () {
      if (mounted) setState(() => _isActive = false);
    });
  }

  void _scrubTo(double localDy, double trackHeight) {
    if (!widget.scrollController.hasClients) return;
    final double fraction = ((localDy - _trackTopInset) / trackHeight).clamp(
      0.0,
      1.0,
    );
    final DateTime? date = widget.days[_dayIndexAt(fraction)].date;
    final int monthKey = date == null ? -2 : date.year * 12 + date.month;
    if (monthKey != _lastHapticMonthKey) {
      _lastHapticMonthKey = monthKey;
      HapticFeedback.selectionClick();
    }
    widget.scrollController.jumpTo(
      fraction * widget.scrollController.position.maxScrollExtent,
    );
    setState(() => _fraction = fraction);
  }

  void _startScrub(_ScrubberEdge edge, double localDy, double trackHeight) {
    _hideTimer?.cancel();
    setState(() {
      _edge = edge;
      _isDragging = true;
      _isActive = true;
    });
    _scrubTo(localDy, trackHeight);
  }

  void _endScrub() {
    setState(() => _isDragging = false);
    _hideTimer?.cancel();
    _hideTimer = Timer(_idleBeforeHide, () {
      if (mounted) setState(() => _isActive = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.days.length < 2) return widget.child;
    final double bottomInset =
        widget.trackBottomInset ?? MediaQuery.paddingOf(context).bottom + 72;
    return Stack(
      children: [
        _childWithoutPlatformScrollbar(),
        Positioned.fill(
          top: 0,
          bottom: bottomInset,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double trackHeight =
                  constraints.maxHeight - _trackTopInset * 2;
              return _scrubberOverlay(trackHeight);
            },
          ),
        ),
      ],
    );
  }

  /// The desktop platform scrollbar would sit on the same edge as the
  /// scrubber's thumb, so the scrubber replaces it while it is shown.
  Widget _childWithoutPlatformScrollbar() {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: widget.child,
    );
  }

  Widget _scrubberOverlay(double trackHeight) {
    final EHistoryDateScrubberDay day = widget.days[_dayIndexAt(_fraction)];
    final double thumbCenterY = _trackTopInset + _fraction * trackHeight;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _edgeHitStrip(_ScrubberEdge.left, trackHeight, thumbCenterY),
        _edgeHitStrip(_ScrubberEdge.right, trackHeight, thumbCenterY),
        _dateBubble(day, thumbCenterY),
      ],
    );
  }

  /// Both edges accept a scrub so the scrubber works for either hand; the
  /// thumb, ticks, and bubble appear on the edge last used.
  Widget _edgeHitStrip(
    _ScrubberEdge edge,
    double trackHeight,
    double thumbCenterY,
  ) {
    return Positioned(
      left: edge == _ScrubberEdge.left ? 0 : null,
      right: edge == _ScrubberEdge.right ? 0 : null,
      top: 0,
      bottom: 0,
      width: _hitStripWidth,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onVerticalDragStart: (details) =>
            _startScrub(edge, details.localPosition.dy, trackHeight),
        onVerticalDragUpdate: (details) =>
            _scrubTo(details.localPosition.dy, trackHeight),
        onVerticalDragEnd: (_) => _endScrub(),
        onVerticalDragCancel: _endScrub,
        onTapDown: (details) =>
            _startScrub(edge, details.localPosition.dy, trackHeight),
        onTapUp: (_) => _endScrub(),
        child: edge == _edge
            ? _railWithThumb(trackHeight, thumbCenterY)
            : const SizedBox.expand(),
      ),
    );
  }

  Widget _railWithThumb(double trackHeight, double thumbCenterY) {
    return Stack(
      children: [
        Positioned.fill(
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: _isDragging ? 1 : 0,
            child: CustomPaint(
              painter: _MonthTicksPainter(
                days: widget.days,
                dayStartFractions: _dayStartFractions,
                trackTopInset: _trackTopInset,
                trackHeight: trackHeight,
                tickColor: EColors.textMuted,
                edge: _edge,
              ),
            ),
          ),
        ),
        _thumb(thumbCenterY),
      ],
    );
  }

  Widget _thumb(double centerY) {
    final double height = _isDragging ? 44 : 32;
    final double width = _isDragging ? 6 : 4;
    return Positioned(
      left: _edge == _ScrubberEdge.left ? 3 : null,
      right: _edge == _ScrubberEdge.right ? 3 : null,
      top: centerY - height / 2,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 220),
        opacity: _isDragging ? 1 : (_isActive ? 0.75 : 0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: EColors.accent,
            borderRadius: BorderRadius.circular(width),
            boxShadow: [
              if (_isDragging)
                BoxShadow(
                  color: EColors.accent.withValues(alpha: 0.5),
                  blurRadius: 10,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dateBubble(EHistoryDateScrubberDay day, double thumbCenterY) {
    final bool onLeft = _edge == _ScrubberEdge.left;
    return Positioned(
      left: onLeft ? 20 : null,
      right: onLeft ? null : 20,
      top: thumbCenterY,
      child: FractionalTranslation(
        translation: const Offset(0, -0.5),
        child: IgnorePointer(
          child: AnimatedScale(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutBack,
            alignment: onLeft ? Alignment.centerLeft : Alignment.centerRight,
            scale: _isDragging ? 1 : 0.6,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 150),
              opacity: _isDragging ? 1 : 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: EColors.surfaceRaised.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: EColors.accent.withValues(alpha: 0.45),
                  ),
                  boxShadow: const [
                    BoxShadow(color: Color(0x66000000), blurRadius: 18),
                  ],
                ),
                child: _bubbleText(day, onLeft),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bubbleText(EHistoryDateScrubberDay day, bool onLeft) {
    final DateTime? date = day.date;
    if (day.label != null || date == null) {
      return Text(
        day.label ?? '',
        style: EText.body.medium.copyWith(fontWeight: FontWeight.w700),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: onLeft
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        Text(
          DateFormat('MMM d').format(date),
          style: EText.body.medium.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
        Text(
          DateFormat('yyyy · EEE').format(date),
          style: EText.body.small.muted,
        ),
      ],
    );
  }
}

class _MonthTicksPainter({
  required final List<EHistoryDateScrubberDay> days,
  required final List<double> dayStartFractions,
  required final double trackTopInset,
  required final double trackHeight,
  required final Color tickColor,
  required final _ScrubberEdge edge,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint monthPaint = Paint()
      ..color = tickColor.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    final Paint yearPaint = Paint()
      ..color = tickColor.withValues(alpha: 0.8)
      ..strokeWidth = 1.5;
    for (var index = 1; index < days.length; index++) {
      final DateTime? date = days[index].date;
      final DateTime? previousDate = days[index - 1].date;
      if (date == null || previousDate == null) continue;
      if (date.month == previousDate.month && date.year == previousDate.year) {
        continue;
      }
      final double tickY =
          trackTopInset + dayStartFractions[index] * trackHeight;
      final bool isYearChange = date.year != previousDate.year;
      final double tickLength = isYearChange ? 9 : 4;
      final bool onLeft = edge == _ScrubberEdge.left;
      canvas.drawLine(
        Offset(onLeft ? 1 : size.width - 1, tickY),
        Offset(onLeft ? 1 + tickLength : size.width - 1 - tickLength, tickY),
        isYearChange ? yearPaint : monthPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_MonthTicksPainter oldDelegate) =>
      oldDelegate.days != days ||
      oldDelegate.trackHeight != trackHeight ||
      oldDelegate.edge != edge ||
      oldDelegate.dayStartFractions != dayStartFractions;
}
