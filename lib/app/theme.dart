import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const _brandBlue = Color(0xFF206BDF);
  static const _canvas = Color(0xFFF8FAFC);

  static final lightTheme = _build(
    ColorScheme.fromSeed(seedColor: _brandBlue).copyWith(
      primary: _brandBlue,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFDBEAFE),
      onPrimaryContainer: const Color(0xFF1E3A8A),
      secondary: const Color(0xFF334155),
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFE2E8F0),
      onSecondaryContainer: const Color(0xFF334155),
      tertiary: const Color(0xFF0F766E),
      onTertiary: Colors.white,
      tertiaryContainer: const Color(0xFFCCFBF1),
      onTertiaryContainer: const Color(0xFF134E4A),
      surface: Colors.white,
      onSurface: const Color(0xFF0F172A),
      onSurfaceVariant: const Color(0xFF475569),
      surfaceBright: Colors.white,
      surfaceDim: const Color(0xFFE2E8F0),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: _canvas,
      surfaceContainer: const Color(0xFFF1F5F9),
      surfaceContainerHigh: const Color(0xFFEDF2F7),
      surfaceContainerHighest: const Color(0xFFE2E8F0),
      outline: const Color(0xFF64748B),
      outlineVariant: const Color(0xFFE2E8F0),
      inverseSurface: const Color(0xFF1E293B),
      onInverseSurface: const Color(0xFFF8FAFC),
      surfaceTint: _brandBlue,
    ),
    scaffold: _canvas,
  );

  static final darkTheme = _build(
    ColorScheme.fromSeed(seedColor: _brandBlue, brightness: Brightness.dark),
  );

  static ThemeData _build(ColorScheme colors, {Color? scaffold}) => ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    scaffoldBackgroundColor: scaffold ?? colors.surface,
    fontFamily: 'Sen',
    appBarTheme: AppBarTheme(
      centerTitle: true,
      elevation: 0,
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
      surfaceTintColor: Colors.transparent,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerLowest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.primary, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    cardTheme: CardThemeData(
      color: colors.surface,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}
