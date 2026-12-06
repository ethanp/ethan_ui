import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_text.dart';

/// Pull-down-to-refresh for a scrollable [child]: a ring that fills while
/// pulling, a check once the pull is far enough to refresh on release, then a
/// spinner until [onRefresh] completes. Ticks a selection haptic when armed.
/// ⌘R refreshes too while this is on the current route, for desktop keyboards
/// and mice that cannot pull.
class const EPullToRefresh({
  required final RefreshCallback onRefresh,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<EPullToRefresh> createState() => _EPullToRefreshState();
}

/// Material's own indicator arms at a sixth of the viewport, which is a long
/// reach on a tall gallery grid. Half of that is enough to mean it. The ring
/// completes at this same distance, so it and the armed check read it together.
const double _armedPullViewportFraction = 1 / 12;

class _EPullToRefreshState() extends State<EPullToRefresh> {
  final ValueNotifier<double> _pullExtent = ValueNotifier(0.0);
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey = GlobalKey();
  RefreshIndicatorStatus? _refreshStatus;
  bool _armed = false;

  bool get _isRefreshing =>
      _refreshStatus == RefreshIndicatorStatus.snap ||
      _refreshStatus == RefreshIndicatorStatus.refresh;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_refreshOnCommandR);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_refreshOnCommandR);
    _pullExtent.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      // The indicator only runs the refresh and reports its status. Arming is
      // decided here (see [_trackPull]), so it never reacts to scrolling itself.
      RefreshIndicator.noSpinner(
        key: _refreshIndicatorKey,
        onRefresh: widget.onRefresh,
        onStatusChange: _updateRefreshStatus,
        notificationPredicate: (notification) => false,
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
          if (!_isRefreshing && pullExtent <= 0) return const SizedBox.shrink();

          return _RefreshCue(
            phase: _isRefreshing
                ? _RefreshCuePhase.refreshing
                : _armed
                ? _RefreshCuePhase.armed
                : _RefreshCuePhase.pulling,
            pullExtent: pullExtent,
            viewportHeight: constraints.maxHeight,
          );
        },
      );

  /// Screens beneath the current route stay mounted, so only the current
  /// route answers; otherwise one ⌘R would refresh every screen in the stack.
  bool _refreshOnCommandR(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.keyR ||
        !HardwareKeyboard.instance.isMetaPressed ||
        _isRefreshing ||
        ModalRoute.of(context)?.isCurrent == false) {
      return false;
    }
    unawaited(_refreshIndicatorKey.currentState!.show());
    return true;
  }

  void _updateRefreshStatus(RefreshIndicatorStatus? status) =>
      setState(() => _refreshStatus = status);

  /// Arms while a finger holds the pull past [_armedPullViewportFraction], and
  /// refreshes on the first notification after the finger lets go. That is the
  /// first bounce-back update under bouncing physics and the scroll end under
  /// clamping physics.
  bool _trackPull(ScrollNotification notification) {
    if (notification.depth != 0) return false;

    final double pullExtent = switch (notification) {
      ScrollUpdateNotification(:final dragDetails, :final metrics)
          when dragDetails != null =>
        math.max(0.0, metrics.minScrollExtent - metrics.pixels),
      OverscrollNotification(:final dragDetails, :final overscroll)
          when dragDetails != null =>
        overscroll < 0 ? _pullExtent.value - overscroll : 0.0,
      ScrollEndNotification() => 0.0,
      _ => _pullExtent.value,
    };

    final bool fingerIsPulling = switch (notification) {
      ScrollUpdateNotification(:final dragDetails) ||
      OverscrollNotification(:final dragDetails) => dragDetails != null,
      _ => false,
    };
    if (fingerIsPulling) {
      _setArmed(
        pullExtent >=
            notification.metrics.viewportDimension * _armedPullViewportFraction,
      );
    } else if (_armed &&
        (notification is ScrollUpdateNotification ||
            notification is OverscrollNotification ||
            notification is ScrollEndNotification)) {
      _armed = false;
      unawaited(_refreshIndicatorKey.currentState!.show());
    }

    _pullExtent.value = pullExtent;
    return false;
  }

  void _setArmed(bool armed) {
    if (armed == _armed) return;
    if (armed && _isRefreshing) return;
    _armed = armed;
    if (armed) unawaited(HapticFeedback.selectionClick());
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
    // The armed state alone completes the ring.
    final double progress =
        (pullExtent /
                math.max(1.0, viewportHeight * _armedPullViewportFraction))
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
