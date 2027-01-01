import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'e_selection_area.dart';

/// Selectable text over content laid out one widget per line (a diff, a
/// log): Copy puts a line break between the lines it takes.
///
/// A plain [SelectionArea] writes each selected widget's text back to back,
/// so copied lines run together into one. Each direct line widget should be
/// a single text widget (a line made of several text pieces would get a
/// break between its pieces too).
class const ESelectableLines({super.key, required final Widget child})
    extends StatefulWidget {
  @override
  State<ESelectableLines> createState() => _ESelectableLinesState();
}

class _ESelectableLinesState() extends State<ESelectableLines> {
  final _LineBreakingSelectionDelegate _selectionDelegate =
      _LineBreakingSelectionDelegate();

  @override
  void dispose() {
    _selectionDelegate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ESelectionArea(
      child: SelectionContainer(
        delegate: _selectionDelegate,
        child: widget.child,
      ),
    );
  }
}

class _LineBreakingSelectionDelegate()
    extends StaticSelectionContainerDelegate {
  @override
  SelectedContent? getSelectedContent() {
    final List<String> selectedLines = [
      for (final Selectable selectable in selectables)
        if (selectable.getSelectedContent() case final SelectedContent content)
          content.plainText,
    ];
    if (selectedLines.isEmpty) return null;
    return SelectedContent(plainText: selectedLines.join('\n'));
  }
}
