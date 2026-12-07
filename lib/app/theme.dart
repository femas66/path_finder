import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const brandBlue = Color(0xFF206BDF);
  static const _canvas = Color(0xFFF8FAFC);

  static final lightTheme = _build(
    ColorScheme.fromSeed(seedColor: brandBlue).copyWith(
      primary: brandBlue,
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
      surfaceTint: brandBlue,
    ),
    scaffold: _canvas,
  );

  static final darkTheme = _build(
    ColorScheme.fromSeed(
      seedColor: brandBlue,
      brightness: Brightness.dark,
    ).copyWith(
      surface: const Color(0xFF151E2D),
      surfaceDim: const Color(0xFF0F172A),
      surfaceBright: const Color(0xFF334155),
      surfaceContainerLowest: const Color(0xFF0B1220),
      surfaceContainerLow: const Color(0xFF111B2B),
      surfaceContainer: const Color(0xFF1E293B),
      surfaceContainerHigh: const Color(0xFF253247),
      surfaceContainerHighest: const Color(0xFF334155),
      onSurface: const Color(0xFFF1F5F9),
      onSurfaceVariant: const Color(0xFFCBD5E1),
      outline: const Color(0xFF94A3B8),
      outlineVariant: const Color(0xFF344359),
      tertiaryContainer: const Color(0xFF134E4A),
      onTertiaryContainer: const Color(0xFFCCFBF1),
    ),
    scaffold: const Color(0xFF0F172A),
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
      errorMaxLines: 3,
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
