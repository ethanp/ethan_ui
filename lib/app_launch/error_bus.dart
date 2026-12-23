import 'dart:async';

import 'app_error.dart';

/// App-wide channel for errors the user should see. [EErrorBanner] shows the
/// latest one as a toast whose Copy and Email buttons send
/// the full [AppError.report].
///
/// Push from `catch` blocks, naming the operation and passing the stack trace:
///
/// ```dart
/// try {
///   await goalsRepository.saveGoal(goal);
/// } catch (error, stackTrace) {
///   errorBus.add(AppError('Save goal', error, stackTrace));
///   rethrow;
/// }
/// ```
///
/// [AppErrorCapture] pushes every uncaught error here too.
final errorBus = StreamController<AppError>.broadcast();
