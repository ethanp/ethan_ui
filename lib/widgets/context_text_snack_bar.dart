import 'package:material_ui/material_ui.dart';

import 'package:ethan_utils/ethan_utils.dart';

const _log = ELogger('SnackBar');

extension ContextTextSnackBar on BuildContext {
  /// Shows [message] immediately, dropping the snack bar on screen and any
  /// waiting behind it. Flutter queues snack bars by default, so a burst of
  /// actions would otherwise play back one after another for minutes.
  void textSnackBar(
    String message, {
    Duration duration = const Duration(milliseconds: 4000),
  }) {
    _log.log(message);
    ScaffoldMessenger.of(this)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: SelectableText(message), duration: duration),
      );
  }
}
