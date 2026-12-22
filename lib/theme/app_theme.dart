import 'package:flutter/material.dart';

/// Heybox-inspired neutral graphite theme tokens matching rushhush-docs/design/ui-spec.md.
abstract final class RushColors {
  static const bgRail = Color(0xFF1A1C1F);
  static const bgInput = Color(0xFF1F2225);
  static const bgRecessed = Color(0xFF292B2F);
  static const bgPanel = Color(0xFF2E3137);
  static const bgCanvas = Color(0xFF36393E);
  static const bgSurface = Color(0xFF3B3F47);
  static const bgHover = Color(0xFF464B55);
  static const lineDivider = Color(0xFF303237);
  static const borderSubtle = Color(0xFF3E414B);
  static const borderStrong = Color(0xFF4F545C);

  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFFD2D3D7);
  static const textMuted = Color(0xFF8B8D94);

  static const brandFill = Color(0xFF2D7D46);
  static const brandText = Color(0xFF7DD95E);

  static const accentSfu = Color(0xFF4AA3E8);
  static const accentSfuSoft = Color(0xFF233747);
  static const statusP2p = Color(0xFF7DD95E);
  static const statusP2pSoft = Color(0xFF253A2B);
  static const statusRelay = Color(0xFFFFB40A);
  static const statusRelaySoft = Color(0xFF3F351E);
  static const statusDanger = Color(0xFFF64E54);
  static const statusDangerFill = Color(0xFFD83C3F);
  static const statusDangerSoft = Color(0xFF42282B);
}

ThemeData buildRushTheme() => ThemeData.dark(useMaterial3: true).copyWith(
  scaffoldBackgroundColor: RushColors.bgCanvas,
  colorScheme: const ColorScheme.dark(
    primary: RushColors.accentSfu,
    secondary: RushColors.statusP2p,
    surface: RushColors.bgPanel,
    error: RushColors.statusDanger,
  ),
);
