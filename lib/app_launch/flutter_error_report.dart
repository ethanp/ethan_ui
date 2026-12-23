import 'package:flutter/widgets.dart';

/// The text of a Flutter framework error as the error banner and run log show
/// it: the facts needed to fix it, without Flutter's advice paragraphs,
/// striped-pattern art, or DevTools link.
///
/// Flutter prints its full report to the console only for the first error of
/// each kind; repeats print `Another exception was thrown: ...`. The report
/// must therefore travel with the error rather than be read off the console.
///
/// A RenderFlex overflow reads as:
///
/// ```text
/// RenderFlex overflowed 17 px at the bottom
///   space: 77 px high available, 94 px needed
///   widgets: Column ← DecoratedBox ← Padding ← EAppHeader
///   source: EAppHeader (finances/lib/ui/e_app_header.dart:43:12)
/// ```
class FlutterErrorReport(
  final FlutterErrorDetails details, {

  /// Where the user last pointed, when the error came from a gesture.
  final String? pointerContext,
}) {
  static final _overflowSummaryPattern = RegExp(
    r'overflowed by ([\d.]+) pixels on the (left|right|top|bottom)',
  );

  /// How many widgets of the creator chain (innermost first) to show; the
  /// rest only repeats framework scaffolding.
  static const _nearestWidgetCount = 4;

  /// `Row:file:///Users/x/Active/Flutter/finances/lib/a.dart:43:12`, which
  /// Flutter prints after the widget's name on the same line.
  static final _widgetSourcePattern = RegExp(
    r'(\w+):file://(?:\S*/Flutter/)?(\S+\.dart:\d+:\d+)',
  );

  String get text {
    final String reportText = _exceptionText;
    if (pointerContext == null) return reportText;
    return '$reportText\n$pointerContext';
  }

  String get _exceptionText {
    final Object exception = details.exception;
    if (exception is! FlutterError) {
      return [
        details.exceptionAsString(),
        ..._nearestAppStackFrames,
      ].join('\n');
    }
    final List<DiagnosticsNode> diagnostics = [
      ...exception.diagnostics,
      ...debugTransformDebugCreator(
        details.informationCollector?.call() ?? const [],
      ),
    ];
    final RegExpMatch? overflow = _overflowSummaryPattern.firstMatch(
      details.summary.toString(),
    );
    final BoxConstraints? constraints =
        _renderObjectProperty(diagnostics, 'constraints')?.value
            as BoxConstraints?;
    if (overflow == null || constraints == null) {
      return [
        _descriptionsWithoutAdvice(diagnostics).join('\n').trimRight(),
        ..._nearestAppStackFrames,
      ].join('\n');
    }
    return [
      'RenderFlex overflowed ${overflow[1]} px at the ${overflow[2]}',
      _spaceLine(
        overflowPixels: double.parse(overflow[1]!),
        edge: overflow[2]!,
        constraints: constraints,
      ),
      ?_nearestWidgetsLine(diagnostics),
      ?_errorCausingWidgetSourceLine(diagnostics),
    ].join('\n');
  }

  /// Space along the overflowing axis: the parent's limit, and that limit
  /// plus the overflow, which is what the children asked for.
  String _spaceLine({
    required double overflowPixels,
    required String edge,
    required BoxConstraints constraints,
  }) {
    final bool isHorizontal = edge == 'left' || edge == 'right';
    final double available = isHorizontal
        ? constraints.maxWidth
        : constraints.maxHeight;
    final String axisName = isHorizontal ? 'wide' : 'high';
    if (available.isInfinite) return '  space: unbounded $axisName';
    return '  space: ${_pixels(available)} px $axisName available, '
        '${_pixels(available + overflowPixels)} px needed';
  }

  String? _nearestWidgetsLine(List<DiagnosticsNode> diagnostics) {
    final DiagnosticsNode? creator = _renderObjectProperty(
      diagnostics,
      'creator',
    );
    if (creator == null) return null;
    final List<String> widgetNames = creator.toDescription().split(' ← ');
    return '  widgets: ${widgetNames.take(_nearestWidgetCount).join(' ← ')}';
  }

  /// `source: Row (finances/lib/x.dart:43:12)` for the widget Flutter
  /// names after `The relevant error-causing widget was:`. Null when the app
  /// was not launched with widget creation locations (release builds).
  String? _errorCausingWidgetSourceLine(List<DiagnosticsNode> diagnostics) {
    final DiagnosticsNode? errorCausingWidget = diagnostics
        .where((node) => node.name == 'The relevant error-causing widget was')
        .firstOrNull;
    if (errorCausingWidget == null) return null;
    final RegExpMatch? widgetSource = _widgetSourcePattern.firstMatch(
      errorCausingWidget.toStringDeep(),
    );
    if (widgetSource == null) return null;
    return '  source: ${widgetSource[1]} (${widgetSource[2]})';
  }

  /// A render object property (`creator`, `constraints`, ...) from the first
  /// diagnostics node that has it.
  DiagnosticsNode? _renderObjectProperty(
    List<DiagnosticsNode> diagnostics,
    String propertyName,
  ) {
    for (final DiagnosticsNode node in diagnostics) {
      for (final DiagnosticsNode property in node.getProperties()) {
        if (property.name == propertyName) return property;
      }
    }
    return null;
  }

  /// Errors that are not RenderFlex overflows keep their own description;
  /// only advice, hidden detail, and the striped-pattern art are dropped.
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

  /// `  at: SpendPaceCard.build (package:finances/ui/x.dart:88:14)` for the
  /// first few stack frames in app or shared-package code (or, with none, the
  /// top frames overall), skipping the
  /// Flutter SDK and Dart core frames that sit between the throw and the app.
  List<String> get _nearestAppStackFrames {
    final StackTrace? stack = details.stack;
    if (stack == null) return const [];
    final List<String> appFrames = _appStackFramePattern
        .allMatches(stack.toString())
        .take(_nearestAppFrameCount)
        .map((frame) => '  at: ${frame[1]} (${frame[2]})')
        .toList();
    if (appFrames.isNotEmpty) return appFrames;
    return _topStackFramePattern
        .allMatches(stack.toString())
        .take(_nearestAppFrameCount)
        .map((frame) => '  at: ${frame[1]} (${frame[2]})')
        .toList();
  }

  /// An error thrown wholly inside the Flutter SDK has no app frame; its
  /// own top frames at least name the SDK code that failed.
  static final _topStackFramePattern = RegExp(
    r'^#\d+\s+(\S+)\s+\(([^)]+)\)',
    multiLine: true,
  );

  static const _nearestAppFrameCount = 3;

  static final _appStackFramePattern = RegExp(
    r'^#\d+\s+(\S+)\s+\((package:(?!flutter/|flutter_test/)[^)]+)\)',
    multiLine: true,
  );

  String _pixels(double pixels) =>
      pixels.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');
}
