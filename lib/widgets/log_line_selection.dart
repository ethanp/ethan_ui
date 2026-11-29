import 'dart:collection';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// The log lines currently built under one [LogTextView], by line index, so
/// each line can tell where the selection starts and ends. Lines the
/// selection touches stay built while scrolled away (selection keep-alive).
class SelectedLogLines() {
  final SplayTreeMap<int, LogLineSelection> _lineSelectionsByIndex =
      SplayTreeMap();

  void register(LogLineSelection lineSelection) =>
      _lineSelectionsByIndex[lineSelection.lineIndex] = lineSelection;

  void unregister(LogLineSelection lineSelection) {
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
class LogLineSelection({
  required var int lineIndex,

  /// Shown as one space so it can be selected; copied as an empty line.
  required var bool isBlank,
  required final SelectedLogLines _selectedLogLines,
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

class const SelectableLogLine({
  required final int lineIndex,
  required final bool isBlank,
  required final SelectedLogLines selectedLogLines,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<SelectableLogLine> createState() => _SelectableLogLineState();
}

class _SelectableLogLineState() extends State<SelectableLogLine> {
  late final LogLineSelection _lineSelection = LogLineSelection(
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
  void didUpdateWidget(covariant SelectableLogLine oldWidget) {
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
