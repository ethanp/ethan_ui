import 'dart:async';

import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

import '../app_launch/app_error.dart';
import '../app_launch/error_bus.dart';
import 'error_snack_bar.dart';

const _logger = ELogger('EErrorBanner');

/// Shows [errorBus] messages as a copyable, emailable toast along the bottom
/// of [child]. Mount it in `MaterialApp.builder` so it stays above every
/// route.
///
/// The toast holds still: the oldest undismissed message stays up, each new
/// distinct message waits behind it (counted as "+N more"), and Dismiss moves
/// to the next. A message already waiting or already dismissed is ignored, so
/// errors that fire every frame, even two taking turns, cannot make the toast
/// flicker or come back after Dismiss.
class const EErrorBanner({
  required final String emailSubject,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<EErrorBanner> createState() => _EErrorBannerState();
}

class _EErrorBannerState() extends State<EErrorBanner> {
  StreamSubscription<AppError>? _errorBusSubscription;
  final List<AppError> _waitingErrors = [];
  final Set<String> _dismissedMessages = {};

  /// `MaterialApp.builder` sits above the navigator's overlay, and the
  /// toast's selectable text needs one.
  late final OverlayEntry _toastEntry = OverlayEntry(
    builder: (_) => _bottomToast(),
  );

  @override
  void initState() {
    super.initState();
    _errorBusSubscription = errorBus.stream.listen(_showError);
  }

  @override
  void dispose() {
    _errorBusSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Overlay(initialEntries: [_toastEntry]),
      ],
    );
  }

  Widget _bottomToast() {
    if (_waitingErrors.isEmpty) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        top: false,
        child: ErrorSnackBar(
          error: _waitingErrors.first,
          moreErrorCount: _waitingErrors.length - 1,
          emailSubject: widget.emailSubject,
          onDismiss: _dismissCurrentError,
        ),
      ),
    );
  }

  void _showError(AppError error) {
    if (_waitingErrors.any((waiting) => waiting.message == error.message)) {
      return;
    }
    if (_dismissedMessages.contains(error.message)) return;
    _waitingErrors.add(error);
    _logger.error(error.message);
    _toastEntry.markNeedsBuild();
  }

  void _dismissCurrentError() {
    _dismissedMessages.add(_waitingErrors.removeAt(0).message);
    _toastEntry.markNeedsBuild();
  }
}
