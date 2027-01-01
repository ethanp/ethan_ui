import 'dart:convert';
import 'dart:io';

import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter/widgets.dart';

const _logger = ELogger('StartupTimeNote');

/// Notes how long an installed Mac app took from [launch][StartupTimeNote.new]
/// to its first frame on screen, for Workbench's Dashboard. Does nothing in a
/// local run, a test or on the phone.
class StartupTimeNote() {
  static const _launchesKept = 200;

  final Stopwatch _sinceLaunch = Stopwatch()..start();

  /// Call once the widgets binding is initialized.
  Future<void> writeOnFirstFrame() async {
    if (!Platform.isMacOS) return;
    final RegExpMatch? installed = RegExp(r'^/Applications/([^/]+)\.app/')
        .firstMatch(Platform.resolvedExecutable);
    final String? home = Platform.environment['HOME'];
    if (installed == null || home == null) return;
    await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
    _sinceLaunch.stop();
    try {
      final notes = File(
        '$home/Library/Application Support/app_startup_times/'
        '${installed[1]}.jsonl',
      );
      await notes.parent.create(recursive: true);
      final List<String> earlier = await notes.exists()
          ? await notes.readAsLines()
          : const [];
      await notes.writeAsString(
        [
          ...earlier.skip(
            earlier.length < _launchesKept
                ? 0
                : earlier.length - _launchesKept + 1,
          ),
          jsonEncode({
            'at': DateTime.now().millisecondsSinceEpoch,
            'ms': _sinceLaunch.elapsedMilliseconds,
          }),
          '',
        ].join('\n'),
      );
    } on FileSystemException catch (error, stackTrace) {
      _logger.warn('Could not note the startup time', error, stackTrace);
    }
  }
}
