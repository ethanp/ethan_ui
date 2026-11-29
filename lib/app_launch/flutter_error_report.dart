import 'package:flutter/widgets.dart';

/// The text of a Flutter framework error as the error banner and run log show
/// it: what went wrong and which widget did it, without Flutter's advice
/// paragraphs, striped-pattern art, or DevTools link.
///
/// Flutter prints its full report to the console only for the first error of
/// each kind; repeats print `Another exception was thrown: ...`. The report
/// must therefore travel with the error rather than be read off the console.
class FlutterErrorReport(final FlutterErrorDetails details) {
  /// Render object properties that locate a layout error. `creator` is the
  /// chain of widgets that built the render object, innermost first.
  static const _locatingPropertyNames = ['creator', 'constraints', 'size'];

  String get text {
    final Object exception = details.exception;
    if (exception is! FlutterError) return details.exceptionAsString();
    final String summary = details.summary.toString().replaceAll(
      RegExp(r'\.$'),
      '',
    );
    final List<DiagnosticsNode> diagnostics = [
      ...exception.diagnostics,
      ...debugTransformDebugCreator(
        details.informationCollector?.call() ?? const [],
      ),
    ];
    final List<String> locatingLines = [
      ..._locatingLines(diagnostics),
      ..._errorCausingWidgetSourceLine(diagnostics),
    ];
    if (locatingLines.isNotEmpty) return [summary, ...locatingLines].join('\n');
    return _descriptionsWithoutAdvice(diagnostics).join('\n').trimRight();
  }

  /// `widget: Row <- SizedBox ...`, `constraints: ...`, `size: ...` from the
  /// first render object in [diagnostics] that carries them.
  List<String> _locatingLines(List<DiagnosticsNode> diagnostics) {
    final List<String> lines = [];
    for (final DiagnosticsNode node in diagnostics) {
      for (final DiagnosticsNode property in node.getProperties()) {
        final String? name = property.name;
        if (!_locatingPropertyNames.contains(name)) continue;
        final String label = name == 'creator' ? 'widget' : name!;
        lines.add('  $label: ${property.toDescription()}');
      }
      if (lines.isNotEmpty) return lines;
    }
    return lines;
  }

  /// `source: Row (spend_trends/lib/x.dart:43:12)` for the widget Flutter
  /// names after `The relevant error-causing widget was:`. Empty when the app
  /// was not launched with widget creation locations (release builds, tests).
  List<String> _errorCausingWidgetSourceLine(
    List<DiagnosticsNode> diagnostics,
  ) {
    final int introIndex = diagnostics.indexWhere(
      (node) => node.toString().contains('relevant error-causing widget'),
    );
    if (introIndex < 0) return [];
    final String afterIntro = diagnostics
        .skip(introIndex + 1)
        .map((node) => node.toStringDeep())
        .join('\n');
    final RegExpMatch? widgetSource = _widgetSourcePattern.firstMatch(
      afterIntro,
    );
    if (widgetSource == null) return [];
    return ['  source: ${widgetSource[1]} (${widgetSource[2]})'];
  }

  /// `Row:file:///Users/x/Active/Flutter/spend_trends/lib/a.dart:43:12`.
  static final _widgetSourcePattern = RegExp(
    r'^\s*(\w+):(?:file://)?(?:.*/Flutter/)?(\S+?)\.?$',
    multiLine: true,
  );

  List<String> _descriptionsWithoutAdvice(List<DiagnosticsNode> diagnostics) {
    return diagnostics
        .where(
          (node) =>
              node.level != DiagnosticLevel.hint &&
              node.level != DiagnosticLevel.hidden &&
              node.level != DiagnosticLevel.fine,
        )
        .map((node) => node.toStringDeep())
        .where((text) => !text.startsWith('◢'))
        .toList();
  }
}
