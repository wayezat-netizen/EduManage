/// The three themes from the prototype, each defined as [AppTokens] +
/// a matching [ThemeData]. Users switch at runtime; the choice is persisted
/// per-user in `profiles.preferences`.
library;

import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// Identifies each theme. `id` matches the prototype's `data-theme` value.
enum AppThemeId {
  cleanBlue('clean-blue', 'Clean Blue'),
  warmSage('warm-sage', 'Warm Sage'),
  softLavender('soft-lavender', 'Soft Lavender');

  const AppThemeId(this.id, this.label);
  final String id;
  final String label;

  static AppThemeId fromId(String? id) => AppThemeId.values.firstWhere(
        (t) => t.id == id,
        orElse: () => AppThemeId.cleanBlue,
      );
}

class AppThemes {
  const AppThemes._();

  static const _shadowMd = [
    BoxShadow(color: Color(0x0F000000), blurRadius: 16, offset: Offset(0, 4)),
  ];

  // ── Clean Blue ────────────────────────────────────────────────────────────
  static const cleanBlueTokens = AppTokens(
    navy: Color(0xFF1A1F36),
    royal: Color(0xFF4A7BF7),
    royalLight: Color(0xFF6B93FA),
    gold: Color(0xFF4A7BF7),
    bg: Color(0xFFF7F8FA),
    bg2: Color(0xFFEFF1F5),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF1A1F36),
    gray: Color(0xFF6E7487),
    border: Color(0xFFE5E7EC),
    green: Color(0xFF22A06B),
    greenLt: Color(0xFFDFFCF0),
    red: Color(0xFFE34850),
    redLt: Color(0xFFFFEDEE),
    amber: Color(0xFFE58E26),
    amberLt: Color(0xFFFFF4E5),
    sidebarBg: Color(0xFFFFFFFF),
    sidebarActiveBg: Color(0xFFEEF2FF),
    sidebarActiveColor: Color(0xFF4A7BF7),
    radius: 14,
    radiusSm: 10,
    radiusLg: 20,
    shadowMd: _shadowMd,
  );

  // ── Warm Sage ─────────────────────────────────────────────────────────────
  static const warmSageTokens = AppTokens(
    navy: Color(0xFF2D3B2D),
    royal: Color(0xFF2D7A4F),
    royalLight: Color(0xFF3A9963),
    gold: Color(0xFF2D7A4F),
    bg: Color(0xFFF6F5F0),
    bg2: Color(0xFFEFEEE8),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF2D3B2D),
    gray: Color(0xFF6B7268),
    border: Color(0xFFE3E1D9),
    green: Color(0xFF2D7A4F),
    greenLt: Color(0xFFE3F5ED),
    red: Color(0xFFC9434E),
    redLt: Color(0xFFFCEAEC),
    amber: Color(0xFFC68B2C),
    amberLt: Color(0xFFFEF3E2),
    sidebarBg: Color(0xFFFDFCF8),
    sidebarActiveBg: Color(0xFFE5F0DA),
    sidebarActiveColor: Color(0xFF2D7A4F),
    radius: 14,
    radiusSm: 10,
    radiusLg: 20,
    shadowMd: _shadowMd,
  );

  // ── Soft Lavender ─────────────────────────────────────────────────────────
  static const softLavenderTokens = AppTokens(
    navy: Color(0xFF292548),
    royal: Color(0xFF6C63FF),
    royalLight: Color(0xFF8B83FF),
    gold: Color(0xFF6C63FF),
    bg: Color(0xFFF6F5FA),
    bg2: Color(0xFFEEEDF5),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF292548),
    gray: Color(0xFF6E6B82),
    border: Color(0xFFE3E1EE),
    green: Color(0xFF22A06B),
    greenLt: Color(0xFFDFFCF0),
    red: Color(0xFFE34850),
    redLt: Color(0xFFFFEDEE),
    amber: Color(0xFFD4892E),
    amberLt: Color(0xFFFEF3E2),
    sidebarBg: Color(0xFFFFFFFF),
    sidebarActiveBg: Color(0xFFEEECFF),
    sidebarActiveColor: Color(0xFF6C63FF),
    radius: 14,
    radiusSm: 10,
    radiusLg: 20,
    shadowMd: _shadowMd,
  );

  static AppTokens tokensFor(AppThemeId id) => switch (id) {
        AppThemeId.cleanBlue => cleanBlueTokens,
        AppThemeId.warmSage => warmSageTokens,
        AppThemeId.softLavender => softLavenderTokens,
      };

  static ThemeData themeFor(AppThemeId id) {
    final t = tokensFor(id);
    return ThemeData(
      useMaterial3: true,
      extensions: [t],
      scaffoldBackgroundColor: t.bg,
      // Comfortable, platform-appropriate control density on every device.
      visualDensity: VisualDensity.adaptivePlatformDensity,
      // Smooth, consistent transitions for full-page routes (welcome/login)
      // across every platform.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: t.royal,
        primary: t.royal,
        surface: t.surface,
        error: t.red,
      ),
      dividerColor: t.border,
      fontFamily: 'Inter',
      appBarTheme: AppBarTheme(
        backgroundColor: t.surface,
        foregroundColor: t.text,
        elevation: 0,
        scrolledUnderElevation: 0.5,
      ),
      cardTheme: CardThemeData(
        color: t.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.radius),
          side: BorderSide(color: t.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.radiusSm),
          borderSide: BorderSide(color: t.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.radiusSm),
          borderSide: BorderSide(color: t.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: t.royal,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(t.radiusSm),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }
}
