import 'package:material_ui/material_ui.dart';

import 'package:ethan_utils/ethan_utils.dart';

const _log = ELogger('SnackBar');

extension ContextTextSnackBar on BuildContext {
  void textSnackBar(
    String message, {
    Duration duration = const Duration(milliseconds: 4000),
  }) {
    _log.log(message);
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(content: SelectableText(message), duration: duration),
    );
  }
}
