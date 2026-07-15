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
  static const _shadow = [
    BoxShadow(color: Color(0x0A000000), blurRadius: 3, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x08000000), blurRadius: 2, offset: Offset(0, 1)),
  ];
  static const _shadowMd = [
    BoxShadow(color: Color(0x0F000000), blurRadius: 16, offset: Offset(0, 4)),
  ];
  static const _shadowLg = [
    BoxShadow(color: Color(0x1A000000), blurRadius: 40, offset: Offset(0, 12)),
  ];

  static const AppTokens cleanBlue = AppTokens(
    navy: Color(0xFF1A1F36), navyDeep: Color(0xFF12152B), navyMid: Color(0xFF2A3050),
    royal: Color(0xFF4A7BF7), royalLight: Color(0xFF6B93FA), royalHover: Color(0xFF3A6AE6),
    gold: Color(0xFF4A7BF7), goldLight: Color(0xFF6B93FA), goldDark: Color(0xFF3A6AE6),
    goldGlow: Color(0x2E4A7BF7),
    bg: Color(0xFFF7F8FA), bg2: Color(0xFFEFF1F5), white: Color(0xFFFFFFFF), surface: Color(0xFFFFFFFF),
    text: Color(0xFF1A1F36), gray: Color(0xFF6E7487), grayLt: Color(0xFF9CA3B5),
    border: Color(0xFFE5E7EC), border2: Color(0xFFD1D5DE),
    green: Color(0xFF22A06B), greenLt: Color(0xFFDFFCF0),
    red: Color(0xFFE34850), redLt: Color(0xFFFFEDEE),
    amber: Color(0xFFE58E26), amberLt: Color(0xFFFFF4E5),
    blueLt: Color(0xFFEEF2FF),
    radius: 14, radiusSm: 10, radiusLg: 20,
    shadow: _shadow, shadowMd: _shadowMd, shadowLg: _shadowLg,

    // --- Sidebar: deep navy #002855, subtle top-to-bottom depth only ---
    sidebarBg: Color(0xFF002855),
    sidebarGradient: [Color(0xFF001A38), Color(0xFF002855)],
    sidebarBorder: Color(0x334A90D9),
    sidebarText: Color(0xFFE3EBF5), sidebarTextLt: Color(0xFF93A9C4),
    sidebarHover: Color(0x14FFFFFF), sidebarActiveBg: Color(0x334A90D9),
    sidebarActiveColor: Color(0xFFFFFFFF), sidebarActiveBar: Color(0xFF4A90D9),
    sidebarBrandColor: Color(0xFFFFFFFF),
    sidebarLogoStart: Color(0xFF002855), sidebarLogoEnd: Color(0xFF4A90D9),
    sidebarLogoColor: Color(0xFFFFFFFF),
    sidebarFootBorder: Color(0x334A90D9), sidebarFootText: Color(0xFF93A9C4),
    sidebarBadgeBg: Color(0xFF4A90D9), sidebarBadgeColor: Color(0xFFFFFFFF),
  );

  static const AppTokens warmSage = AppTokens(
    navy: Color(0xFF2D3B2D), navyDeep: Color(0xFF1F2B1F), navyMid: Color(0xFF3D4D3D),
    royal: Color(0xFF2D7A4F), royalLight: Color(0xFF3A9963), royalHover: Color(0xFF246B43),
    gold: Color(0xFF2D7A4F), goldLight: Color(0xFF3A9963), goldDark: Color(0xFF246B43),
    goldGlow: Color(0x2E2D7A4F),
    bg: Color(0xFFF6F5F0), bg2: Color(0xFFEFEEE8), white: Color(0xFFFFFFFF), surface: Color(0xFFFFFFFF),
    text: Color(0xFF2D3B2D), gray: Color(0xFF6B7268), grayLt: Color(0xFF9BA396),
    border: Color(0xFFE3E1D9), border2: Color(0xFFD4D1C8),
    green: Color(0xFF2D7A4F), greenLt: Color(0xFFE3F5ED),
    red: Color(0xFFC9434E), redLt: Color(0xFFFCEAEC),
    amber: Color(0xFFC68B2C), amberLt: Color(0xFFFEF3E2),
    blueLt: Color(0xFFEFF5EA),
    radius: 14, radiusSm: 10, radiusLg: 20,
    shadow: _shadow, shadowMd: _shadowMd, shadowLg: _shadowLg,
    sidebarBg: Color(0xFFFDFCF8),
    sidebarGradient: [Color(0xFFFDFCF8), Color(0xFFFDFCF8)],
    sidebarBorder: Color(0xFFE8E6DE),
    sidebarText: Color(0xFF4A5248), sidebarTextLt: Color(0xFF8A9186),
    sidebarHover: Color(0xFFF2F0E8), sidebarActiveBg: Color(0xFFE5F0DA),
    sidebarActiveColor: Color(0xFF2D7A4F), sidebarActiveBar: Color(0xFF2D7A4F),
    sidebarBrandColor: Color(0xFF2D3B2D),
    sidebarLogoStart: Color(0xFF2D7A4F), sidebarLogoEnd: Color(0xFF3A9963),
    sidebarLogoColor: Color(0xFFFFFFFF),
    sidebarFootBorder: Color(0xFFE8E6DE), sidebarFootText: Color(0xFF6B7268),
    sidebarBadgeBg: Color(0xFF2D7A4F), sidebarBadgeColor: Color(0xFFFFFFFF),
  );

  static const AppTokens softLavender = AppTokens(
    navy: Color(0xFF292548), navyDeep: Color(0xFF1E1A3A), navyMid: Color(0xFF3D3860),
    royal: Color(0xFF6C63FF), royalLight: Color(0xFF8B83FF), royalHover: Color(0xFF5B52EE),
    gold: Color(0xFF6C63FF), goldLight: Color(0xFF8B83FF), goldDark: Color(0xFF5B52EE),
    goldGlow: Color(0x2E6C63FF),
    bg: Color(0xFFF6F5FA), bg2: Color(0xFFEEEDF5), white: Color(0xFFFFFFFF), surface: Color(0xFFFFFFFF),
    text: Color(0xFF292548), gray: Color(0xFF6E6B82), grayLt: Color(0xFF9D9AB2),
    border: Color(0xFFE3E1EE), border2: Color(0xFFD2D0E0),
    green: Color(0xFF22A06B), greenLt: Color(0xFFDFFCF0),
    red: Color(0xFFE34850), redLt: Color(0xFFFFEDEE),
    amber: Color(0xFFD4892E), amberLt: Color(0xFFFEF3E2),
    blueLt: Color(0xFFEEECFF),
    radius: 14, radiusSm: 10, radiusLg: 20,
    shadow: _shadow, shadowMd: _shadowMd, shadowLg: _shadowLg,
    sidebarBg: Color(0xFFFFFFFF),
    sidebarGradient: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
    sidebarBorder: Color(0xFFECEAF5),
    sidebarText: Color(0xFF4A4762), sidebarTextLt: Color(0xFF9D9AB2),
    sidebarHover: Color(0xFFF5F3FC), sidebarActiveBg: Color(0xFFEEECFF),
    sidebarActiveColor: Color(0xFF6C63FF), sidebarActiveBar: Color(0xFF6C63FF),
    sidebarBrandColor: Color(0xFF292548),
    sidebarLogoStart: Color(0xFF6C63FF), sidebarLogoEnd: Color(0xFF8B83FF),
    sidebarLogoColor: Color(0xFFFFFFFF),
    sidebarFootBorder: Color(0xFFECEAF5), sidebarFootText: Color(0xFF6E6B82),
    sidebarBadgeBg: Color(0xFF6C63FF), sidebarBadgeColor: Color(0xFFFFFFFF),
  );

  static AppTokens tokensFor(AppThemeId id) => switch (id) {
        AppThemeId.cleanBlue => cleanBlue,
        AppThemeId.warmSage => warmSage,
        AppThemeId.softLavender => softLavender,
      };

  static ThemeData themeFor(AppThemeId id) {
    final t = tokensFor(id);
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: t.bg,
      fontFamily: 'Inter',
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
        surface: t.white, // 'background' deprecated — surface replaces it
        error: t.red,
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800),
        headlineMedium: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w700),
        titleLarge: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w700),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: t.white,
        foregroundColor: t.text,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: t.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.radius),
          side: BorderSide(color: t.border),
        ),
      ),
      extensions: [t],
    );
  }
}