import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_text.dart';

/// Pull-down-to-refresh for a scrollable [child]: a ring that fills while
/// pulling, a check once the pull is far enough to refresh on release, then a
/// spinner until [onRefresh] completes. Ticks a selection haptic when armed.
class const EPullToRefresh({
  required final RefreshCallback onRefresh,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<EPullToRefresh> createState() => _EPullToRefreshState();
}

class _EPullToRefreshState() extends State<EPullToRefresh> {
  final ValueNotifier<double> _pullExtent = ValueNotifier(0.0);
  RefreshIndicatorStatus? _status;

  @override
  void dispose() {
    _pullExtent.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      RefreshIndicator.noSpinner(
        onRefresh: widget.onRefresh,
        onStatusChange: _updateStatus,
        notificationPredicate: _isRefreshScroll,
        child: NotificationListener<ScrollNotification>(
          onNotification: _trackPull,
          child: widget.child,
        ),
      ),
      Positioned.fill(
        child: IgnorePointer(child: LayoutBuilder(builder: _refreshCue)),
      ),
    ],
  );

  Widget _refreshCue(BuildContext context, BoxConstraints constraints) =>
      ValueListenableBuilder<double>(
        valueListenable: _pullExtent,
        builder: (context, pullExtent, _) {
          final _RefreshCuePhase? phase = switch (_status) {
            RefreshIndicatorStatus.drag when pullExtent > 0 =>
              _RefreshCuePhase.pulling,
            RefreshIndicatorStatus.armed when pullExtent > 0 =>
              _RefreshCuePhase.armed,
            RefreshIndicatorStatus.snap ||
            RefreshIndicatorStatus.refresh => _RefreshCuePhase.refreshing,
            _ => null,
          };

          if (phase == null) return const SizedBox.shrink();
          return _RefreshCue(
            phase: phase,
            pullExtent: pullExtent,
            viewportHeight: constraints.maxHeight,
          );
        },
      );

  void _updateStatus(RefreshIndicatorStatus? status) {
    if (status == RefreshIndicatorStatus.armed && _pullExtent.value > 0) {
      unawaited(HapticFeedback.selectionClick());
    }
    setState(() => _status = status);
  }

  bool _isRefreshScroll(ScrollNotification notification) {
    // Only a pull that was still armed at release can refresh during the bounce.
    if (notification is ScrollUpdateNotification &&
        (_status == RefreshIndicatorStatus.drag ||
            (_status == RefreshIndicatorStatus.armed &&
                _pullExtent.value == 0)) &&
        notification.dragDetails == null) {
      return false;
    }
    return defaultScrollNotificationPredicate(notification);
  }

  bool _trackPull(ScrollNotification notification) {
    if (notification.depth != 0) return false;

    _pullExtent.value = switch (notification) {
      ScrollUpdateNotification(:final dragDetails, :final metrics)
          when dragDetails != null =>
        math.max(0.0, metrics.minScrollExtent - metrics.pixels),
      OverscrollNotification(:final dragDetails, :final overscroll)
          when dragDetails != null =>
        overscroll < 0 ? _pullExtent.value - overscroll : 0.0,
      ScrollEndNotification() => 0.0,
      _ => _pullExtent.value,
    };
    return false;
  }
}

enum _RefreshCuePhase(final String label) {
  pulling('Pull to refresh'),
  armed('Release to refresh'),
  refreshing('Refreshing…'),
}

class const _RefreshCue({
  required final _RefreshCuePhase phase,
  required final double pullExtent,
  required final double viewportHeight,
}) extends StatelessWidget {
  static const double _ringDiameter = 32;

  @override
  Widget build(BuildContext context) {
    final bool armed = phase == _RefreshCuePhase.armed;
    final bool refreshing = phase == _RefreshCuePhase.refreshing;
    final double reveal = phase == _RefreshCuePhase.pulling
        ? (pullExtent / _ringDiameter).clamp(0.0, 1.0)
        : 1.0;
    final double cueHeight = armed ? _ringDiameter + 20 : _ringDiameter;
    final double top = refreshing
        ? 12.0
        : ((pullExtent - cueHeight) / 2).clamp(-_ringDiameter / 2, 12.0);

    return Stack(
      children: [
        Positioned(
          top: top,
          left: 12,
          right: 12,
          child: Semantics(
            liveRegion: true,
            excludeSemantics: true,
            label: phase.label,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Opacity(
                  opacity: reveal,
                  child: Transform.scale(scale: reveal, child: _ring(context)),
                ),
                if (armed) _releaseCaption(context),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _ring(BuildContext context) {
    final bool armed = phase == _RefreshCuePhase.armed;
    final bool refreshing = phase == _RefreshCuePhase.refreshing;
    // Approximate Material's pull distance. The armed state alone completes the ring.
    final double progress = (6 * pullExtent / math.max(1.0, viewportHeight))
        .clamp(0.0, 0.95);

    return Container(
      width: _ringDiameter,
      height: _ringDiameter,
      decoration: BoxDecoration(
        color: armed ? EColors.accent : EColors.surface,
        shape: BoxShape.circle,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (!armed)
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: CircularProgressIndicator(
                  value: refreshing ? null : progress,
                  strokeWidth: 2,
                  strokeCap: StrokeCap.round,
                  color: EColors.accentGlow,
                  backgroundColor: EColors.border,
                ),
              ),
            ),
          if (phase == _RefreshCuePhase.pulling)
            Icon(
              Icons.arrow_downward_rounded,
              size: 16,
              color: EColors.textPrimary,
            ),
          if (armed)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.75, end: 1),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Icon(
                Icons.check_rounded,
                size: 20,
                color: EColors.textPrimary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _releaseCaption(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        phase.label,
        textAlign: TextAlign.center,
        style: EText.label.small.copyWith(
          color: EColors.textPrimary,
          fontWeight: FontWeight.w600,
          shadows: const [Shadow(color: EColors.background, blurRadius: 4)],
        ),
      ),
    );
  }
}
