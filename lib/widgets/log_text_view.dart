import 'dart:collection';

import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// One rendered log line for [LogTextView].
class const LogTextLine({
  required final String text,
  final Color? color,
  final FontWeight? fontWeight,
});

/// Pattern-based color override applied after a line's base color.
class const LogLineHighlight({
  /// Matched against each log line (without a trailing newline).
  required final Pattern pattern,
  required final Color color,
  final FontWeight fontWeight = FontWeight.w600,
}) {
  bool matches(String line) => pattern.matchesLogLine(line);
}

extension on Pattern {
  bool matchesLogLine(String line) {
    final pattern = this;
    if (pattern is RegExp) return pattern.hasMatch(line);
    return line.contains(pattern);
  }
}

/// Selectable monospace log text pane with optional scroll/hug controls.
///
/// Pass either [log] (split on newlines) or [lines]. When both are provided,
/// [lines] wins.
class const LogTextView({
  super.key,

  /// Raw log dump; split on `\n` into lines.
  final String? log,

  /// Pre-colored lines (e.g. from [AppLogEntry] level mapping).
  final List<LogTextLine>? lines,

  /// Base monospace style; per-line color/weight overlays this.
  required final TextStyle textStyle,
  final ScrollController? controller,
  final double? maxHeight,
  final String emptyMessage = '(no log yet)',
  final List<LogLineHighlight> highlights = const [],

  /// Lines before the last line matching this are hidden until the eye toggle
  /// reveals them (e.g. pre–hot-restart flutter run output).
  final Pattern? hideLogBeforeLastMatchOf,
  final EdgeInsetsGeometry padding = const EdgeInsets.all(12),

  /// When true and scroll controls are off with no external controller, uses a
  /// reverse list so newest content stays visible.
  final bool reverse = false,

  /// Icon-only scroll-to-bottom and hug-to-bottom controls.
  final bool showScrollControls = true,

  /// Idle icon color for scroll controls.
  final Color? controlColor,

  /// Color when hug-to-bottom is active.
  final Color? controlActiveColor,
}) extends StatefulWidget {
  @override
  State<LogTextView> createState() => _LogTextViewState();
}

class _LogTextViewState() extends State<LogTextView> {
  final FocusNode _selectionFocusNode = FocusNode(debugLabel: 'LogTextView');
  final _SelectedLogLines _selectedLogLines = _SelectedLogLines();
  ScrollController? _ownedController;
  bool _hugBottom = true;
  bool _programmaticScrollInProgress = false;
  bool _showPrecedingLog = false;
  List<LogTextLine> _allLines = const [];
  String? _cachedLog;
  var _lastHideBeforeMatchIndex = -1;

  ScrollController get _scrollController =>
      widget.controller ?? _ownedController!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _ownedController = ScrollController();
    }
    _scrollController.addListener(_updateHugBottomFromScroll);
    _replaceCachedLines();
  }

  @override
  void didUpdateWidget(LogTextView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_updateHugBottomFromScroll);
      _ownedController?.removeListener(_updateHugBottomFromScroll);
      _ownedController?.dispose();
      _ownedController = null;
      if (widget.controller == null) {
        _ownedController = ScrollController();
      }
      _scrollController.addListener(_updateHugBottomFromScroll);
    }
    if (widget.hideLogBeforeLastMatchOf == null) {
      _showPrecedingLog = false;
    }
    final logUnchanged =
        widget.log == oldWidget.log && widget.lines == oldWidget.lines;
    if (logUnchanged) {
      if (widget.hideLogBeforeLastMatchOf !=
          oldWidget.hideLogBeforeLastMatchOf) {
        _rescanHideBeforeMatches();
      }
      return;
    }
    _adoptUpdatedLog();
    if (_hugBottom) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollToBottomIfHugging(),
      );
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateHugBottomFromScroll);
    _ownedController?.dispose();
    _selectionFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final firstVisibleIndex = _firstVisibleIndexHidingEarlierLog();
    final visibleLines = firstVisibleIndex == null
        ? _allLines
        : _allLines.sublist(firstVisibleIndex);
    final canRevealPreceding =
        widget.hideLogBeforeLastMatchOf != null &&
        _lastHideBeforeMatchIndex > 0;

    if (visibleLines.isEmpty) {
      if (widget.maxHeight == null) return _emptyState();
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.maxHeight!),
        child: _emptyState(),
      );
    }

    final body = _selectableLogLines(visibleLines);

    final scrollable = Scrollbar(controller: _scrollController, child: body);

    final withControls = widget.showScrollControls
        ? Stack(
            children: [
              Positioned.fill(child: scrollable),
              Positioned(
                right: 4,
                bottom: 4,
                child: _scrollControls(canRevealPreceding: canRevealPreceding),
              ),
            ],
          )
        : scrollable;

    if (widget.maxHeight == null) return withControls;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: widget.maxHeight!),
      child: withControls,
    );
  }

  Widget _scrollControls({required bool canRevealPreceding}) {
    final idleColor =
        widget.controlColor ?? widget.textStyle.color?.withValues(alpha: 0.55);
    final activeColor =
        widget.controlActiveColor ??
        widget.textStyle.color ??
        Colors.blueAccent;

    return Material(
      type: MaterialType.transparency,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (canRevealPreceding)
            IconButton(
              tooltip: _showPrecedingLog
                  ? 'Hide earlier log'
                  : 'Show earlier log',
              onPressed: _togglePrecedingLogVisibility,
              iconSize: 20,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 32, height: 32),
              icon: Icon(
                _showPrecedingLog
                    ? Icons.visibility
                    : Icons.visibility_off_outlined,
                color: _showPrecedingLog ? activeColor : idleColor,
              ),
            ),
          IconButton(
            tooltip: 'Scroll to bottom',
            onPressed: _scrollToBottomOnce,
            iconSize: 20,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            icon: Icon(Icons.arrow_circle_down, color: idleColor),
          ),
          IconButton(
            tooltip: _hugBottom ? 'Stop hugging bottom' : 'Hug bottom',
            onPressed: _toggleHugBottom,
            iconSize: 20,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            icon: Icon(
              _hugBottom ? Icons.push_pin : Icons.push_pin_outlined,
              color: _hugBottom ? activeColor : idleColor,
            ),
          ),
        ],
      ),
    );
  }

  void _adoptUpdatedLog() {
    final providedLines = widget.lines;
    if (providedLines != null) {
      _allLines = providedLines;
      _cachedLog = null;
      _rescanHideBeforeMatches();
      return;
    }
    final logText = widget.log;
    if (logText == null || logText.isEmpty) {
      _allLines = const [];
      _cachedLog = logText ?? '';
      _lastHideBeforeMatchIndex = -1;
      return;
    }
    final previousLog = _cachedLog;
    if (previousLog != null &&
        previousLog.isNotEmpty &&
        logText.startsWith(previousLog)) {
      _appendLogSuffix(logText.substring(previousLog.length));
      _cachedLog = logText;
      return;
    }
    _replaceCachedLines();
  }

  void _replaceCachedLines() {
    final providedLines = widget.lines;
    if (providedLines != null) {
      _allLines = providedLines;
      _cachedLog = null;
      _rescanHideBeforeMatches();
      return;
    }
    final logText = widget.log;
    if (logText == null || logText.isEmpty) {
      _allLines = const [];
      _cachedLog = logText ?? '';
      _lastHideBeforeMatchIndex = -1;
      return;
    }
    _allLines = logText.split('\n').mapL((line) => LogTextLine(text: line));
    _cachedLog = logText;
    _rescanHideBeforeMatches();
  }

  void _appendLogSuffix(String suffix) {
    if (suffix.isEmpty) return;
    if (_allLines.isEmpty) {
      _allLines = suffix.split('\n').mapL((line) => LogTextLine(text: line));
      _rescanHideBeforeMatches();
      return;
    }
    final parts = suffix.split('\n');
    final lastLine = _allLines.last;
    final mutableLines = List<LogTextLine>.of(_allLines);
    mutableLines[mutableLines.length - 1] = LogTextLine(
      text: lastLine.text + parts.first,
      color: lastLine.color,
      fontWeight: lastLine.fontWeight,
    );
    final firstNewIndex = mutableLines.length - 1;
    for (var index = 1; index < parts.length; index++) {
      mutableLines.add(LogTextLine(text: parts[index]));
    }
    _allLines = mutableLines;
    _scanHideBeforeMatchesFrom(firstNewIndex);
  }

  void _rescanHideBeforeMatches() {
    _lastHideBeforeMatchIndex = -1;
    _scanHideBeforeMatchesFrom(0);
  }

  void _scanHideBeforeMatchesFrom(int startIndex) {
    final hideBeforePattern = widget.hideLogBeforeLastMatchOf;
    if (hideBeforePattern == null) return;
    for (var index = startIndex; index < _allLines.length; index++) {
      if (hideBeforePattern.matchesLogLine(_allLines[index].text)) {
        _lastHideBeforeMatchIndex = index;
      }
    }
  }

  int? _firstVisibleIndexHidingEarlierLog() {
    if (widget.hideLogBeforeLastMatchOf == null || _showPrecedingLog) {
      return null;
    }
    if (_lastHideBeforeMatchIndex <= 0) return null;
    return _lastHideBeforeMatchIndex;
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: widget.padding,
        child: Text(
          widget.emptyMessage,
          style: widget.textStyle.copyWith(fontStyle: FontStyle.italic),
        ),
      ),
    );
  }

  Widget _selectableLogLines(List<LogTextLine> logLines) {
    return SelectionArea(
      focusNode: _selectionFocusNode,
      child: ListView.builder(
        controller: _scrollController,
        reverse:
            widget.reverse &&
            widget.controller == null &&
            !widget.showScrollControls,
        padding: widget.padding,
        itemCount: logLines.length,
        itemBuilder: (context, index) {
          final line = logLines[index];
          final highlight = _firstHighlightMatchingLine(line.text);
          return _SelectableLogLine(
            lineIndex: index,
            isBlank: line.text.isEmpty,
            selectedLogLines: _selectedLogLines,
            child: Text(
              // An empty Text has nothing to select, so a blank line would
              // drop out of a copied selection. Its stand-in space copies as
              // nothing (see _LogLineSelection).
              line.text.isEmpty ? ' ' : line.text,
              style: widget.textStyle.copyWith(
                color: highlight?.color ?? line.color ?? widget.textStyle.color,
                fontWeight:
                    highlight?.fontWeight ??
                    line.fontWeight ??
                    widget.textStyle.fontWeight,
              ),
            ),
          );
        },
      ),
    );
  }

  LogLineHighlight? _firstHighlightMatchingLine(String line) {
    for (final highlight in widget.highlights) {
      if (highlight.matches(line)) return highlight;
    }
    return null;
  }

  void _toggleHugBottom() {
    final enableHug = !_hugBottom;
    setState(() => _hugBottom = enableHug);
    if (enableHug) _scrollToBottomOnce();
  }

  void _scrollToBottomOnce() =>
      _jumpToBottomUntilExtentSettles(remainingFrames: 10);

  /// Wrapped lines have unknown heights, so [ScrollPosition.maxScrollExtent]
  /// is an estimate until the last lines are laid out. Jump, let that frame
  /// lay them out, and jump again while the extent keeps growing.
  void _jumpToBottomUntilExtentSettles({required int remainingFrames}) {
    if (!_scrollController.hasClients) return;
    _programmaticScrollInProgress = true;
    final ScrollPosition position = _scrollController.position;
    position.jumpTo(position.maxScrollExtent);
    WidgetsBinding.instance.ensureVisualUpdate();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bool belowBottom =
          _scrollController.hasClients &&
          _scrollController.position.pixels <
              _scrollController.position.maxScrollExtent;
      if (belowBottom && remainingFrames > 0) {
        _jumpToBottomUntilExtentSettles(remainingFrames: remainingFrames - 1);
        return;
      }
      _programmaticScrollInProgress = false;
    });
  }

  void _scrollToBottomIfHugging() {
    if (!_hugBottom) return;
    _scrollToBottomOnce();
  }

  void _togglePrecedingLogVisibility() {
    setState(() => _showPrecedingLog = !_showPrecedingLog);
  }

  void _updateHugBottomFromScroll() {
    if (!_scrollController.hasClients || _programmaticScrollInProgress) return;
    final position = _scrollController.position;
    final isNearBottom = position.pixels >= position.maxScrollExtent - 50;
    if (_hugBottom && !isNearBottom) {
      setState(() => _hugBottom = false);
    } else if (!_hugBottom && isNearBottom) {
      setState(() => _hugBottom = true);
    }
  }
}

/// The log lines currently built under one [LogTextView], by line index, so
/// each line can tell where the selection starts and ends. Lines the
/// selection touches stay built while scrolled away (selection keep-alive).
class _SelectedLogLines() {
  final SplayTreeMap<int, _LogLineSelection> _lineSelectionsByIndex =
      SplayTreeMap();

  void register(_LogLineSelection lineSelection) =>
      _lineSelectionsByIndex[lineSelection.lineIndex] = lineSelection;

  void unregister(_LogLineSelection lineSelection) {
    if (_lineSelectionsByIndex[lineSelection.lineIndex] != lineSelection) {
      return;
    }
    _lineSelectionsByIndex.remove(lineSelection.lineIndex);
  }

  /// -1 when no line holds selected text.
  int get lastSelectedLineIndex {
    for (final lineIndex in _lineSelectionsByIndex.keys.toList().reversed) {
      if (_lineSelectionsByIndex[lineIndex]!.holdsSelectedText) {
        return lineIndex;
      }
    }
    return -1;
  }
}

/// [SelectionArea] joins the text of separate [Text] widgets with nothing in
/// between, so a multi-line selection would copy as one run-on line. Each log
/// line puts its own line break back when the selection continues past it.
class _LogLineSelection({
  required var int lineIndex,

  /// Shown as one space so it can be selected; copied as an empty line.
  required var bool isBlank,
  required final _SelectedLogLines _selectedLogLines,
}) extends StaticSelectionContainerDelegate {
  bool get holdsSelectedText => value.status == SelectionStatus.uncollapsed;

  @override
  SelectedContent? getSelectedContent() {
    final SelectedContent? lineContent = super.getSelectedContent();
    if (lineContent == null) return null;
    final String lineText = isBlank ? '' : lineContent.plainText;
    final String lineBreak = _selectedLogLines.lastSelectedLineIndex > lineIndex
        ? '\n'
        : '';
    return SelectedContent(plainText: '$lineText$lineBreak');
  }
}

class const _SelectableLogLine({
  required final int lineIndex,
  required final bool isBlank,
  required final _SelectedLogLines selectedLogLines,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_SelectableLogLine> createState() => _SelectableLogLineState();
}

class _SelectableLogLineState() extends State<_SelectableLogLine> {
  late final _LogLineSelection _lineSelection = _LogLineSelection(
    lineIndex: widget.lineIndex,
    isBlank: widget.isBlank,
    selectedLogLines: widget.selectedLogLines,
  );

  @override
  void initState() {
    super.initState();
    widget.selectedLogLines.register(_lineSelection);
  }

  @override
  void didUpdateWidget(covariant _SelectableLogLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    _lineSelection.isBlank = widget.isBlank;
    if (oldWidget.lineIndex == widget.lineIndex) return;
    oldWidget.selectedLogLines.unregister(_lineSelection);
    _lineSelection.lineIndex = widget.lineIndex;
    widget.selectedLogLines.register(_lineSelection);
  }

  @override
  void dispose() {
    widget.selectedLogLines.unregister(_lineSelection);
    _lineSelection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      SelectionContainer(delegate: _lineSelection, child: widget.child);
}
