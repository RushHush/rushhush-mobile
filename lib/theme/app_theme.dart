import 'package:flutter/material.dart';

/// Carbon Frost theme tokens matching rushhush-docs/design/rushhush-ui.pen.
abstract final class RushColors {
  static const bgCanvas = Color(0xFF0B0D10);
  static const bgRail = Color(0xFF0F1217);
  static const bgPanel = Color(0xFF141820);
  static const bgSurface = Color(0xFF1B202B);
  static const borderSubtle = Color(0xFF242A36);
  static const borderStrong = Color(0xFF323B4D);
  static const textPrimary = Color(0xFFF1F5F9);
  static const textSecondary = Color(0xFF94A3B8);
  static const textMuted = Color(0xFF64748B);
  static const accentSfu = Color(0xFF4A9FD8);
  static const accentSfuSoft = Color(0xFF15293A);
  static const statusP2p = Color(0xFF22C55E);
  static const statusP2pSoft = Color(0xFF122A1D);
  static const statusRelay = Color(0xFFF59E0B);
  static const statusRelaySoft = Color(0xFF2D2211);
  static const statusDanger = Color(0xFFEF4444);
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
