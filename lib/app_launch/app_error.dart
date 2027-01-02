import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter/foundation.dart';

import '../widgets/error_report_body.dart';

/// An error the user should see. The toast shows [message]; its Copy and
/// Email buttons send [report], which holds what is needed to find the cause.
///
/// Create it where the error is caught: [occurredAt] is the construction time.
/// [_stackTrace] is null only when the error never had one, such as a status
/// message.
class AppError(
  /// What was being done, such as `Save goal`.
  final String _operation,
  final Object _error,
  final StackTrace? _stackTrace, {

  /// Shown instead of the error's own text when that is too long to read.
  final String? _summary,

  /// Text for [report] that replaces the error's own text, such as Flutter's
  /// full console description of a framework error.
  final String? _fullDescription,
}) {
  static const _recentLogEntryCount = 75;

  /// More lines on the app for every [report], such as the version of the
  /// server it talks to, read as the report is made.
  static List<String> Function() moreAboutApp = () => const [];

  final DateTime occurredAt = DateTime.now();

  String get message => '$_operation: ${_summary ?? _error}';

  /// [message], app and platform, the full error, the log entries leading up
  /// to it, and the unabridged stack trace. [title] names the app.
  String report({required String title}) => ErrorReportBody(
    createdAt: occurredAt,
    summary: message,
    sections: [
      ErrorReportSection('App', [
        '$title on ${defaultTargetPlatform.name}, $_buildMode build',
        ...moreAboutApp(),
      ]),
      ErrorReportSection('Error (${_error.runtimeType})', [
        (_fullDescription ?? '$_error').trimRight(),
      ]),
      ErrorReportSection('Log before the error', _logBeforeError),
    ],
    stackTrace: _stackTrace,
  ).toString();

  static String get _buildMode {
    if (kReleaseMode) return 'release';
    return kProfileMode ? 'profile' : 'debug';
  }

  /// Leaves out this error's own log entry, whose text and stack trace the
  /// report already has.
  List<String> get _logBeforeError {
    final List<AppLogEntry> earlierEntries = appLogBuffer.entries
        .where(
          (entry) =>
              !entry.timestamp.isAfter(occurredAt) &&
              !identical(entry.error, _error),
        )
        .toList();
    return earlierEntries
        .skip(
          (earlierEntries.length - _recentLogEntryCount).clamp(
            0,
            earlierEntries.length,
          ),
        )
        .map((entry) => entry.formattedText)
        .toList();
  }
}
