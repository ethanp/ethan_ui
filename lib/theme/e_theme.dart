import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'e_colors.dart';
import 'e_dithered_gradient.dart';
import 'e_input.dart';
import 'e_layout.dart';
import 'e_text.dart';

abstract final class ETheme() {
  static ThemeData get material3Dark {
    _ensureIbmPlexMono();
    final colorScheme = ColorScheme.dark(
      surface: EColors.surface,
      primary: EColors.accent,
      onPrimary: EColors.textPrimary,
      secondary: EColors.accentGlow,
      onSecondary: EColors.background,
      error: EColors.danger,
      onError: EColors.textPrimary,
      onSurface: EColors.textPrimary,
      outline: EColors.border,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: EText.proseFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: EColors.background,
      canvasColor: EColors.background,
      dividerColor: EColors.border,
      splashFactory: InkRipple.splashFactory,
      textTheme: EText.textTheme,
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: EColors.surface,
        contentPadding: EdgeInsets.all(ELayout.spaceMd),
        border: EInput.outlineSm,
        enabledBorder: EInput.outlineSm,
        focusedBorder: EInput.outlineSmFocused,
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: EColors.textPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: EText.title,
        iconTheme: const IconThemeData(color: EColors.textSecondary),
      ),
      cardTheme: CardThemeData(
        color: EColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: const RoundedRectangleBorder(
          borderRadius: ELayout.borderRadiusMd,
          side: BorderSide(color: EColors.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: EColors.accent,
          foregroundColor: EColors.textPrimary,
          disabledBackgroundColor: EColors.surfaceRaised,
          disabledForegroundColor: EColors.textMuted,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: const RoundedRectangleBorder(
            borderRadius: ELayout.borderRadiusSm,
          ),
          textStyle: EText.section,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: EColors.textSecondary,
          disabledForegroundColor: EColors.textMuted,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: const BorderSide(color: EColors.borderStrong),
          shape: const RoundedRectangleBorder(
            borderRadius: ELayout.borderRadiusSm,
          ),
          textStyle: EText.section,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: EColors.accentGlow,
          textStyle: EText.section,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return EColors.textPrimary;
          }
          return EColors.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return EColors.accent;
          return EColors.surfaceRaised;
        }),
        trackOutlineColor: WidgetStateProperty.all(EColors.border),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: EColors.accentGlow,
        textColor: EColors.textPrimary,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: EColors.surfaceRaised,
        contentTextStyle: EText.body.medium.primary,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(
          borderRadius: ELayout.borderRadiusSm,
          side: BorderSide(color: EColors.border),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        constraints: BoxConstraints(maxWidth: ELayout.sheetMaxWidth),
        // Solid, so a sheet that draws no surface of its own still hides the
        // screen behind it.
        backgroundColor: EColors.backgroundLift,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(ELayout.radiusXl),
          ),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: EColors.surface,
        titleTextStyle: EText.sectionTitle,
        contentTextStyle: EText.body.medium,
        shape: const RoundedRectangleBorder(
          borderRadius: ELayout.borderRadiusLg,
          side: BorderSide(color: EColors.border),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: EColors.accentGlow,
        circularTrackColor: EColors.accentSoft,
      ),
      dividerTheme: const DividerThemeData(
        color: EColors.border,
        thickness: 1,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 56,
        elevation: 0,
        backgroundColor: EColors.backgroundLift,
        indicatorColor: EColors.accent.withValues(alpha: 0.28),
        overlayColor: WidgetStateProperty.all(Colors.transparent),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return EText.label.small.copyWith(
            fontWeight: selected ? FontWeight.w700 : EText.emphasisWeight,
            color: selected ? EColors.accent : EColors.textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? EColors.accent : EColors.textMuted,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: EColors.surfaceRaised,
        selectedColor: EColors.accentSoft,
        disabledColor: EColors.surface,
        deleteIconColor: EColors.textMuted,
        labelStyle: EText.caption.copyWith(color: EColors.textSecondary),
        secondaryLabelStyle: EText.caption.copyWith(color: EColors.accentGlow),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        shape: const RoundedRectangleBorder(
          borderRadius: ELayout.borderRadiusSm,
          side: BorderSide(color: EColors.border),
        ),
        side: const BorderSide(color: EColors.border),
        brightness: Brightness.dark,
      ),
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: EColors.textSecondary,
        displayColor: EColors.textPrimary,
      ),
    );
  }

  static void _ensureIbmPlexMono() {
    if (!GoogleFonts.config.allowRuntimeFetching) return;
    GoogleFonts.ibmPlexMono();
  }

  /// Widget tests use Ahem / empty icon glyphs unless the fonts are
  /// registered, and paint gradients plain (banded) until the dither shader
  /// is loaded: widgets load it in the background, which completes at no
  /// predictable frame of a widget test.
  static Future<void> loadAssetsForWidgetTests() async {
    await loadFontsForWidgetTests();
    // After the fonts, whose loading unloads the shader.
    await EDitheredGradient.loadShaderForWidgetTests();
  }

  /// [loadAssetsForWidgetTests] without the dither shader, for tests that
  /// write no pictures. Layout is the same, and a test's software renderer
  /// takes a second or more to draw a phone's backdrop through the shader.
  /// Unloads the shader if an earlier test loaded it.
  static Future<void> loadFontsForWidgetTests() async {
    EDitheredGradient.stayPlainForWidgetTests();
    GoogleFonts.config.allowRuntimeFetching = false;
    final fontsDir = _materialFontsDir();
    if (fontsDir == null) return;

    await _loadFamilyFromFile(
      fontsDir,
      fileName: 'Roboto-Regular.ttf',
      families: const ['IBMPlexMono', 'Roboto'],
    );
    await _loadAppleSystemSans(fontsDir);
    await _loadFamilyFromFile(
      fontsDir,
      fileName: 'MaterialIcons-Regular.otf',
      families: const ['MaterialIcons'],
    );
    await _loadBundledFonts();
  }

  /// The font names chart and diagram text uses on Apple platforms. The app
  /// draws them in San Francisco, which is wider than Roboto, so a test
  /// that lays text out in Roboto fits what the app then clips. Where the
  /// system's San Francisco file exists (any Mac), use it; elsewhere fall
  /// back to Roboto.
  static Future<void> _loadAppleSystemSans(String materialFontsDir) async {
    const families = [
      'CupertinoSystemText',
      '.AppleSystemUIFont',
      '.SF Pro Text',
    ];
    const systemFontsDir = '/System/Library/Fonts';
    if (File('$systemFontsDir/SFNS.ttf').existsSync()) {
      await _loadFamilyFromFile(
        systemFontsDir,
        fileName: 'SFNS.ttf',
        families: families,
      );
      return;
    }
    await _loadFamilyFromFile(
      materialFontsDir,
      fileName: 'Roboto-Regular.ttf',
      families: families,
    );
  }

  /// Text ([EText.proseFamily]) and titles ([EText.serifTitle]) use fonts from
  /// ethan_ui's own assets, which widget tests do not register on their own:
  /// without this, they render as placeholder blocks in screenshots.
  static Future<void> _loadBundledFonts() async {
    await _loadBundledFamily(EText.proseFamily, const [
      'SourceSansPro-Regular.ttf',
      'SourceSansPro-SemiBold.ttf',
      'SourceSansPro-Bold.ttf',
      'SourceSansPro-Italic.ttf',
      'SourceSansPro-SemiBoldItalic.ttf',
      'SourceSansPro-BoldItalic.ttf',
    ]);
    await _loadBundledFamily('packages/ethan_ui/Fraunces', const [
      'Fraunces-Variable.ttf',
    ]);
  }

  static Future<void> _loadBundledFamily(
    String family,
    List<String> fileNames,
  ) async {
    final loader = FontLoader(family);
    for (final fileName in fileNames) {
      loader.addFont(rootBundle.load('packages/ethan_ui/fonts/$fileName'));
    }
    await loader.load();
  }

  static Future<void> _loadFamilyFromFile(
    String fontsDir, {
    required String fileName,
    required List<String> families,
  }) async {
    final fontFile = File('$fontsDir/$fileName');
    if (!fontFile.existsSync()) return;
    final bytes = await fontFile.readAsBytes();
    for (final family in families) {
      final loader = FontLoader(family);
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
    }
  }

  static String? _materialFontsDir() {
    final flutterRoot = Platform.environment['FLUTTER_ROOT'];
    if (flutterRoot != null) {
      final bundled = '$flutterRoot/bin/cache/artifacts/material_fonts';
      if (Directory(bundled).existsSync()) return bundled;
    }
    const homebrew =
        '/opt/homebrew/share/flutter/bin/cache/artifacts/material_fonts';
    if (Directory(homebrew).existsSync()) return homebrew;
    return null;
  }
}
