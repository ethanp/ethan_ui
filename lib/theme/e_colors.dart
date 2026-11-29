import 'package:material_ui/material_ui.dart';

abstract final class EColors() {
  static const background = Color(0xFF1A1B2E);
  static const backgroundLift = Color(0xFF252A3A);
  static const surface = Color(0xFF2F3542);
  static const surfaceRaised = Color(0xFF3A4151);
  static const surfaceInset = Color(0xFF141628);

  static const border = Color(0xFF3A4151);
  static const borderStrong = Color(0xFF4A5568);
  static const bevelHighlight = Color(0x33FFFFFF);
  static const bevelShadow = Color(0x66000000);

  static const frostFill = Color(0xCC1A1B2E);
  static const frostBorder = Color(0x33FFFFFF);

  static const textPrimary = Color(0xFFF8FAFC);
  static const textSecondary = Color(0xFFE2E8F0);
  static const textTertiary = Color(0xFFCBD5E1);
  static const textMuted = Color(0xFF94A3B8);

  static const accent = Color(0xFF6B73FF);
  static const accentDeep = Color(0xFF4A52E0);
  static const accentSoft = Color(0xFF2A2F5C);
  static const accentGlow = Color(0xFF8B93FF);

  static const platformIos = accentGlow;
  static const platformIosSoft = accentSoft;
  static const platformMacos = Color(0xFFD5DEE9);
  static const platformMacosSoft = Color(0xFF2A323E);

  static const success = Color(0xFF81C784);
  static const successSoft = Color(0xFF1E3324);
  static const pending = Color(0xFF6EC4D2);
  static const pendingSoft = Color(0xFF17343A);
  static const warning = Color(0xFFFFB74D);
  static const warningSoft = Color(0xFF3A2E12);
  static const danger = Color(0xFFE57373);
  static const dangerSoft = Color(0xFF3A2224);

  static const mono = Color(0xFFD1D9E6);

  /// Gold of the measure being charted (bars, window, all-time line).
  static const chartMeasureGold = Color(0xFFD4B84C);

  static const scaffoldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF252A3A), background, Color(0xFF141628)],
    stops: [0.0, 0.42, 1.0],
  );

  /// Soft blue-grey teal light falling from the top of a screen.
  static const ambientGlowGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x385E8F94), Color(0x001A1B2E)],
  );

  /// Warm maroon-gold ember glow rising from a screen's lower right, so
  /// translucent glass panels have warm and cool light to pick up.
  static const ambientEmberGlowGradient = RadialGradient(
    center: Alignment(1.1, 1.05),
    radius: 1.15,
    colors: [Color(0x2E8A4A3A), Color(0x14A0783C), Color(0x001A1B2E)],
    stops: [0, 0.45, 1],
  );

  /// Translucent glass fill for raised panels: catches more light at the
  /// upper left, lets the backdrop glow through toward the lower right.
  static const glassPanelGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x24FFFFFF), Color(0x0FFFFFFF), Color(0x08FFFFFF)],
    stops: [0, 0.4, 1],
  );

  /// Reflection across the top edge of a glass panel.
  static const glassSheenGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x1FFFFFFF), Color(0x00FFFFFF)],
    stops: [0, 0.35],
  );

  static const glassEdge = Color(0x2EFFFFFF);

  static const metalPanelGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3A4151), Color(0xFF2F3542)],
  );

  static const metalRowGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2F3542), Color(0xFF252A3A)],
  );

  static final Map<Color, LinearGradient> _tintedMetalGradients = {};

  /// Metal plate leaning toward [accent]. The lighter the accent, the less of
  /// it is mixed in, so [textPrimary] stays readable on the plate even for the
  /// near-white macOS accent.
  static LinearGradient tintedMetalGradient(Color accent) {
    return _tintedMetalGradients.putIfAbsent(accent, () {
      final double accentStrength = (0.45 - 0.3 * accent.computeLuminance())
          .clamp(0.12, 0.45);
      return LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(surfaceRaised, accent, accentStrength)!,
          Color.lerp(backgroundLift, accent, accentStrength * 0.22 / 0.45)!,
        ],
      );
    });
  }
}
