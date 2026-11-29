import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/e_colors.dart';
import '../theme/e_layout.dart';
import 'log_text_view.dart';

/// In-app viewer for [appLogBuffer] entries (filter, clear, hug), painted
/// with [EColors] / [ELayout].
///
/// The visible lines are recomputed only when the buffer or the filter
/// changes, never during build, so a chatty app does not make the log pane
/// re-filter and re-scroll on every frame.
class const EAppLogViewer({
  final String emptyMessage = 'No logs yet',
  final bool showClearButton = true,
  final double logFontSize = 12,

  /// When set, the log body is height-capped instead of [Expanded].
  final double? maxBodyHeight,
}) extends StatefulWidget {
  @override
  State<EAppLogViewer> createState() => _EAppLogViewerState();
}

class _EAppLogViewerState() extends State<EAppLogViewer> {
  final TextEditingController _filterController = TextEditingController();
  RegExp? _filterRegex;
  bool _filterIsInvalidRegex = false;
  List<LogTextLine> _visibleLines = const [];
  int _totalEntryCount = 0;

  @override
  void initState() {
    super.initState();
    _filterController.addListener(_applyFilterText);
    appLogBuffer.addListener(_refreshVisibleLines);
    _totalEntryCount = appLogBuffer.entries.length;
    _visibleLines = _linesMatchingFilter();
  }

  @override
  void dispose() {
    appLogBuffer.removeListener(_refreshVisibleLines);
    _filterController.dispose();
    super.dispose();
  }

  void _applyFilterText() {
    final String filterText = _filterController.text;
    RegExp? filterRegex;
    var invalid = false;
    if (filterText.isNotEmpty) {
      try {
        filterRegex = RegExp(filterText, caseSensitive: false);
      } on FormatException {
        invalid = true;
      }
    }
    _filterRegex = filterRegex;
    _filterIsInvalidRegex = invalid;
    _refreshVisibleLines();
  }

  void _refreshVisibleLines() {
    if (!mounted) return;
    setState(() {
      _totalEntryCount = appLogBuffer.entries.length;
      _visibleLines = _linesMatchingFilter();
    });
  }

  List<LogTextLine> _linesMatchingFilter() {
    final RegExp? filterRegex = _filterRegex;
    return [
      for (final entry in appLogBuffer.entries)
        if (filterRegex == null || filterRegex.hasMatch(entry.formattedText))
          LogTextLine(
            text: entry.formattedText,
            color: _colorForLogLevel(entry.level),
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: EColors.backgroundLift,
      shape: RoundedRectangleBorder(
        borderRadius: ELayout.borderRadiusMd,
        side: BorderSide(color: EColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(),
          Container(height: 1, color: EColors.border),
          _logTextPane(),
        ],
      ),
    );
  }

  Widget _header() {
    final String countLabel = _filterRegex == null && !_filterIsInvalidRegex
        ? 'Logs ($_totalEntryCount)'
        : 'Logs (${_visibleLines.length} / $_totalEntryCount)';
    return Padding(
      padding: EdgeInsets.fromLTRB(
        ELayout.spaceMd,
        ELayout.spaceSm,
        ELayout.spaceSm,
        ELayout.spaceSm,
      ),
      child: Row(
        children: [
          Text(
            countLabel,
            style: TextStyle(
              color: EColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(width: ELayout.spaceSm),
          Expanded(child: _filterField()),
          if (widget.showClearButton) _clearButton(),
        ],
      ),
    );
  }

  Widget _filterField() {
    final borderColor = _filterIsInvalidRegex
        ? EColors.danger
        : EColors.border;
    return TextField(
      controller: _filterController,
      style: TextStyle(
        color: EColors.textPrimary,
        fontFamily: 'monospace',
        fontSize: 13,
      ),
      cursorColor: EColors.accent,
      decoration: InputDecoration(
        isDense: true,
        hintText: 'filter regex… e.g. ERROR| or WARN',
        hintStyle: TextStyle(color: EColors.textTertiary, fontSize: 13),
        filled: true,
        fillColor: EColors.surface,
        contentPadding: EdgeInsets.symmetric(
          horizontal: ELayout.spaceSm,
          vertical: ELayout.spaceXs + 2,
        ),
        border: OutlineInputBorder(
          borderRadius: ELayout.borderRadiusSm,
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: ELayout.borderRadiusSm,
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: ELayout.borderRadiusSm,
          borderSide: BorderSide(color: borderColor, width: 1.5),
        ),
        suffixIcon: _filterController.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear filter',
                onPressed: _filterController.clear,
                iconSize: 16,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 28,
                  height: 28,
                ),
                icon: Icon(Icons.cancel, color: EColors.textTertiary),
              ),
      ),
    );
  }

  Widget _clearButton() {
    return IconButton(
      tooltip: 'Clear logs',
      onPressed: appLogBuffer.clear,
      iconSize: 18,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.symmetric(horizontal: ELayout.spaceSm),
      constraints: const BoxConstraints.tightFor(width: 36, height: 32),
      icon: Icon(Icons.clear_all, color: EColors.textTertiary),
    );
  }

  Widget _logTextPane() {
    final viewer = LogTextView(
      lines: _visibleLines,
      emptyMessage: widget.emptyMessage,
      maxHeight: widget.maxBodyHeight,
      padding: EdgeInsets.symmetric(
        horizontal: ELayout.spaceMd,
        vertical: ELayout.spaceSm,
      ),
      textStyle: TextStyle(
        color: EColors.textSecondary,
        fontFamily: 'monospace',
        fontSize: widget.logFontSize,
        height: 1.35,
      ),
      controlColor: EColors.textTertiary,
      controlActiveColor: EColors.accent,
    );

    if (widget.maxBodyHeight != null) return viewer;
    return Expanded(child: viewer);
  }

  Color _colorForLogLevel(AppLogLevel level) => switch (level) {
    AppLogLevel.info => EColors.textSecondary,
    AppLogLevel.warning => EColors.warning,
    AppLogLevel.error => EColors.danger,
    AppLogLevel.fine => EColors.textTertiary,
  };
}
