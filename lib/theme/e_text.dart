import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'e_colors.dart';
import 'e_layout.dart';

abstract final class EText() {
  /// The family of the app's general text: Source Sans Pro, bundled with
  /// ethan_ui. Spelled with its package path rather than passed as `package:`,
  /// which [TextStyle.copyWith] would also prefix onto any family a caller
  /// swaps in (monospace, the chart font).
  static const proseFamily = 'packages/ethan_ui/SourceSansPro';

  /// The weight that sets a name or control apart from the details beside it.
  /// Source Sans Pro has no 500: asking for it draws Regular.
  static const emphasisWeight = FontWeight.w600;

  /// San Francisco, for charts and diagrams ([ETextStyleModifiers.inChartFont]).
  static String? get _chartFamily {
    if (kIsWeb) return null;
    if (Platform.isIOS || Platform.isMacOS) return 'CupertinoSystemText';
    return null;
  }

  static const _chartFamilyFallback = ['.AppleSystemUIFont', '.SF Pro Text'];

  static const _ibmPlexMonoFamily = 'IBMPlexMono';

  /// Spelled with its package path for the same reason as [proseFamily].
  static const _frauncesFamily = 'packages/ethan_ui/Fraunces';

  static double _size(double phoneSize) => ELayout.typeSize(phoneSize);

  static const headline = _EHeadlineScale();
  static const body = _EBodyScale();
  static const label = _ELabelScale();

  /// Titles of screens, panels, cards and sections, in Fraunces: a soft
  /// serif with high stroke contrast, bundled with ethan_ui. Its optical
  /// size follows [fontSize] (Flutter does not set that axis on its own),
  /// so small titles get sturdier strokes and large ones finer detail.
  static TextStyle serifTitle(
    double fontSize, {
    FontWeight weight = FontWeight.w500,
  }) => TextStyle(
    inherit: false,
    decoration: TextDecoration.none,
    fontFamily: _frauncesFamily,
    fontSize: fontSize,
    fontWeight: weight,
    fontVariations: [
      FontVariation.weight(weight.value.toDouble()),
      FontVariation.opticalSize(fontSize),
    ],
    color: EColors.textPrimary,
    height: 1.2,
    letterSpacing: 0,
    textBaseline: TextBaseline.alphabetic,
  );

  /// The title hierarchy every app shares, all in Fraunces. Pick the tier
  /// by what the text titles, never a raw size:
  ///
  /// - [title]: a screen (app bar, screen header)
  /// - [sectionTitle]: a section of a screen ("Monthly totals"), a
  ///   bottom sheet or a dialog
  /// - [cardTitle]: one card or tile within a section
  /// - [eyebrow]: the kind-of-screen line above a screen title
  ///
  /// Titles are sentence case. Numbers and values never use these, even
  /// big ones: they stay in the sans ([headline] scale).
  static TextStyle get title => serifTitle(_size(19));

  static TextStyle get sectionTitle => serifTitle(_size(17));

  static TextStyle get cardTitle => serifTitle(_size(15));

  /// The small spaced line above a screen title naming the kind of screen
  /// ("LINE AGE"), in the same serif; its color comes from the screen's
  /// accent.
  static TextStyle get eyebrow => serifTitle(
    _size(12),
    weight: FontWeight.w600,
  ).copyWith(letterSpacing: 1.4);

  /// The spaced capitals set into the top line of an `EPanel`.
  static TextStyle get frameTitle => label.medium.copyWith(
    color: EColors.accentGlow,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.6,
    height: 1.2,
  );

  static TextStyle get projectName => headline.small;

  static TextStyle get section => label.large;

  static TextStyle get caption => body.small.tertiary;

  static TextStyle get error => body.small.copyWith(color: EColors.danger);

  static TextStyle get mono => TextStyle(
    inherit: false,
    decoration: TextDecoration.none,
    fontFamily: _ibmPlexMonoFamily,
    fontSize: _size(13.5),
    fontWeight: FontWeight.w400,
    color: EColors.mono,
    height: 1.45,
    textBaseline: TextBaseline.alphabetic,
  );

  static TextStyle get monoEmphasis => TextStyle(
    inherit: false,
    decoration: TextDecoration.none,
    fontFamily: _ibmPlexMonoFamily,
    fontSize: _size(14.5),
    fontWeight: FontWeight.w500,
    color: EColors.accentGlow,
    height: 1.35,
    textBaseline: TextBaseline.alphabetic,
  );

  static TextStyle _proseSans({
    required FontWeight fontWeight,
    required Color color,
    required double height,
    required double letterSpacing,
  }) => TextStyle(
    inherit: false,
    decoration: TextDecoration.none,
    fontFamily: proseFamily,
    fontWeight: fontWeight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
    textBaseline: TextBaseline.alphabetic,
  );

  static TextTheme get textTheme => TextTheme(
    titleLarge: title,
    titleMedium: section,
    bodyMedium: body.medium,
    bodySmall: caption,
    labelSmall: label.small,
  );
}

class const _EHeadlineScale() {
  TextStyle get _base => EText._proseSans(
    fontWeight: FontWeight.w600,
    color: EColors.textPrimary,
    height: 1.3,
    letterSpacing: -0.3,
  );

  TextStyle get large => _base.copyWith(
    fontSize: EText._size(32),
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.55,
  );

  TextStyle get medium => _base.copyWith(fontSize: EText._size(24));

  TextStyle get small => _base.copyWith(
    fontSize: EText._size(20),
    height: 1.4,
    letterSpacing: -0.2,
  );
}

class const _EBodyScale() {
  TextStyle get _base => EText._proseSans(
    fontWeight: FontWeight.w400,
    color: EColors.textPrimary,
    height: 1.5,
    letterSpacing: 0.1,
  );

  TextStyle get large => _base.copyWith(fontSize: EText._size(18));

  TextStyle get medium => _base.copyWith(fontSize: EText._size(16));

  TextStyle get small =>
      _base.copyWith(fontSize: EText._size(14), color: EColors.textSecondary);

  TextStyle get tiny => _base.copyWith(fontSize: EText._size(10));
}

class const _ELabelScale() {
  TextStyle get _base => EText._proseSans(
    fontWeight: EText.emphasisWeight,
    color: EColors.textPrimary,
    height: 1.4,
    letterSpacing: 0.1,
  );

  TextStyle get large =>
      _base.copyWith(fontSize: EText._size(16), fontWeight: FontWeight.w600);

  TextStyle get medium => _base.copyWith(fontSize: EText._size(14));

  TextStyle get small =>
      _base.copyWith(fontSize: EText._size(12), color: EColors.textSecondary);
}

extension ETextStyleModifiers on TextStyle {
  TextStyle withColor(Color textColor) => copyWith(color: textColor);
  TextStyle size(double fontSize) => copyWith(fontSize: fontSize);
  TextStyle weight(FontWeight fontWeight) => copyWith(fontWeight: fontWeight);

  TextStyle get primary => withColor(EColors.textPrimary);
  TextStyle get secondary => withColor(EColors.textSecondary);
  TextStyle get tertiary => withColor(EColors.textTertiary);
  TextStyle get quaternary => withColor(EColors.textMuted);
  TextStyle get muted => withColor(EColors.textMuted);
  TextStyle get accent => withColor(EColors.accent);
  TextStyle get danger => withColor(EColors.danger);
  TextStyle get white => withColor(Colors.white);

  TextStyle get semibold => weight(FontWeight.w600);
  TextStyle get bold => weight(FontWeight.bold);

  /// Text drawn as part of a chart, calendar heatmap, axis, legend, tooltip
  /// or technical diagram, which stays in San Francisco. A chart card's title
  /// and explanatory sentences are general text and do not take this.
  TextStyle get inChartFont => copyWith(
    fontFamily: EText._chartFamily,
    fontFamilyFallback: EText._chartFamily == null
        ? null
        : EText._chartFamilyFallback,
  );
}
