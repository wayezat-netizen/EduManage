import 'package:flutter/material.dart';
import 'app_tokens.dart';
import 'app_typography.dart';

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
  // Premium/enterprise shadow ramp — restrained, slate-tinted (Stripe/Linear
  // feel). Shadows are cast in slate-900 (#0F172A) at low alpha so cards read
  // as *lifted paper*, never as heavy floating panels.
  static const _shadow = [
    BoxShadow(color: Color(0x0A0F172A), blurRadius: 2, offset: Offset(0, 1)),
  ];
  // Resting elevation for cards (AppCard uses this): a soft, believable lift.
  static const _shadowMd = [
    BoxShadow(
      color: Color(0x120F172A),
      blurRadius: 18,
      offset: Offset(0, 8),
      spreadRadius: -10,
    ),
    BoxShadow(color: Color(0x0A0F172A), blurRadius: 3, offset: Offset(0, 1)),
  ];
  // Overlays / dialogs / popovers only.
  static const _shadowLg = [
    BoxShadow(
      color: Color(0x1F0F172A),
      blurRadius: 28,
      offset: Offset(0, 18),
      spreadRadius: -12,
    ),
    BoxShadow(
      color: Color(0x140F172A),
      blurRadius: 8,
      offset: Offset(0, 4),
      spreadRadius: -4,
    ),
  ];

  // Premium enterprise blue (Stripe/Linear/Vercel register): a single
  // sophisticated blue accent (#2563EB) on a calm slate neutral system, with a
  // restrained shadow ramp and moderate radii. The sidebar is a refined
  // slate-900 chrome with a blue active state. This is the flagship skin.
  static const AppTokens cleanBlue = AppTokens(
    navy: Color(0xFF0F172A),
    navyDeep: Color(0xFF0B1220),
    navyMid: Color(0xFF1E293B),
    royal: Color(0xFF2563EB),
    royalLight: Color(0xFF3B82F6),
    royalHover: Color(0xFF1D4ED8),
    gold: Color(0xFF2563EB),
    goldLight: Color(0xFF3B82F6),
    goldDark: Color(0xFF1D4ED8),
    goldGlow: Color(0x1F2563EB),
    // A cool canvas separates white working surfaces from the page without
    // altering any layout or content.
    bg: Color(0xFFF8FAFC),
    bg2: Color(0xFFF1F5F9),
    white: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF0F172A),
    gray: Color(0xFF64748B),
    grayLt: Color(0xFF94A3B8),
    border: Color(0xFFE2E8F0),
    border2: Color(0xFFCBD5E1),
    green: Color(0xFF16A34A),
    greenLt: Color(0xFFDCFCE7),
    red: Color(0xFFEF4444),
    redLt: Color(0xFFFEF2F2),
    amber: Color(0xFFF59E0B),
    amberLt: Color(0xFFFFFBEB),
    blueLt: Color(0xFFEFF6FF),
    violet: Color(0xFF6366F1),
    violetLt: Color(0xFFEEF2FF),
    radius: 14,
    radiusSm: 10,
    radiusLg: 20,
    shadow: _shadow,
    shadowMd: _shadowMd,
    shadowLg: _shadowLg,

    // --- Sidebar: refined slate-900 chrome, near-flat, blue active pill ---
    sidebarBg: Color(0xFF18294A),
    sidebarGradient: [Color(0xFF1D3159), Color(0xFF152442)],
    sidebarBorder: Color(0x14FFFFFF),
    sidebarText: Color(0xFFCBD5E1),
    sidebarTextLt: Color(0xFF94A3B8),
    // Hover pill = brand indigo (#1E3A8A) at partial alpha over the slate-900
    // chrome — a clear but quiet "this row is live" cue.
    sidebarHover: Color(0x991E3A8A),
    sidebarActiveBg: Color(0x332563EB),
    sidebarActiveColor: Color(0xFFFFFFFF),
    sidebarActiveBar: Color(0xFF3B82F6),
    sidebarBrandColor: Color(0xFFFFFFFF),
    sidebarLogoStart: Color(0xFF2563EB),
    sidebarLogoEnd: Color(0xFF3B82F6),
    sidebarLogoColor: Color(0xFFFFFFFF),
    sidebarFootBorder: Color(0x14FFFFFF),
    sidebarFootText: Color(0xFF94A3B8),
    sidebarBadgeBg: Color(0xFF2563EB),
    sidebarBadgeColor: Color(0xFFFFFFFF),
  );

  static const AppTokens warmSage = AppTokens(
    navy: Color(0xFF2D3B2D),
    navyDeep: Color(0xFF1F2B1F),
    navyMid: Color(0xFF3D4D3D),
    royal: Color(0xFF2D7A4F),
    royalLight: Color(0xFF3A9963),
    royalHover: Color(0xFF246B43),
    gold: Color(0xFF2D7A4F),
    goldLight: Color(0xFF3A9963),
    goldDark: Color(0xFF246B43),
    goldGlow: Color(0x2E2D7A4F),
    bg: Color(0xFFF6F5F0),
    bg2: Color(0xFFEFEEE8),
    white: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF2D3B2D),
    gray: Color(0xFF6B7268),
    grayLt: Color(0xFF9BA396),
    border: Color(0xFFE3E1D9),
    border2: Color(0xFFD4D1C8),
    green: Color(0xFF2D7A4F),
    greenLt: Color(0xFFE3F5ED),
    red: Color(0xFFC9434E),
    redLt: Color(0xFFFCEAEC),
    amber: Color(0xFFC68B2C),
    amberLt: Color(0xFFFEF3E2),
    blueLt: Color(0xFFEFF5EA),
    violet: Color(0xFF6D4EF0),
    violetLt: Color(0xFFECE7FE),
    radius: 14,
    radiusSm: 10,
    radiusLg: 20,
    shadow: _shadow,
    shadowMd: _shadowMd,
    shadowLg: _shadowLg,
    sidebarBg: Color(0xFFFDFCF8),
    sidebarGradient: [Color(0xFFFDFCF8), Color(0xFFFDFCF8)],
    sidebarBorder: Color(0xFFE8E6DE),
    sidebarText: Color(0xFF4A5248),
    sidebarTextLt: Color(0xFF8A9186),
    sidebarHover: Color(0xFFF2F0E8),
    sidebarActiveBg: Color(0xFFE5F0DA),
    sidebarActiveColor: Color(0xFF2D7A4F),
    sidebarActiveBar: Color(0xFF2D7A4F),
    sidebarBrandColor: Color(0xFF2D3B2D),
    sidebarLogoStart: Color(0xFF2D7A4F),
    sidebarLogoEnd: Color(0xFF3A9963),
    sidebarLogoColor: Color(0xFFFFFFFF),
    sidebarFootBorder: Color(0xFFE8E6DE),
    sidebarFootText: Color(0xFF6B7268),
    sidebarBadgeBg: Color(0xFF2D7A4F),
    sidebarBadgeColor: Color(0xFFFFFFFF),
  );

  static const AppTokens softLavender = AppTokens(
    navy: Color(0xFF292548),
    navyDeep: Color(0xFF1E1A3A),
    navyMid: Color(0xFF3D3860),
    royal: Color(0xFF6C63FF),
    royalLight: Color(0xFF8B83FF),
    royalHover: Color(0xFF5B52EE),
    gold: Color(0xFF6C63FF),
    goldLight: Color(0xFF8B83FF),
    goldDark: Color(0xFF5B52EE),
    goldGlow: Color(0x2E6C63FF),
    bg: Color(0xFFF6F5FA),
    bg2: Color(0xFFEEEDF5),
    white: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF292548),
    gray: Color(0xFF6E6B82),
    grayLt: Color(0xFF9D9AB2),
    border: Color(0xFFE3E1EE),
    border2: Color(0xFFD2D0E0),
    green: Color(0xFF22A06B),
    greenLt: Color(0xFFDFFCF0),
    red: Color(0xFFE34850),
    redLt: Color(0xFFFFEDEE),
    amber: Color(0xFFD4892E),
    amberLt: Color(0xFFFEF3E2),
    blueLt: Color(0xFFEEECFF),
    violet: Color(0xFF6C63FF),
    violetLt: Color(0xFFEEECFF),
    radius: 14,
    radiusSm: 10,
    radiusLg: 20,
    shadow: _shadow,
    shadowMd: _shadowMd,
    shadowLg: _shadowLg,
    sidebarBg: Color(0xFFFFFFFF),
    sidebarGradient: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
    sidebarBorder: Color(0xFFECEAF5),
    sidebarText: Color(0xFF4A4762),
    sidebarTextLt: Color(0xFF9D9AB2),
    sidebarHover: Color(0xFFF5F3FC),
    sidebarActiveBg: Color(0xFFEEECFF),
    sidebarActiveColor: Color(0xFF6C63FF),
    sidebarActiveBar: Color(0xFF6C63FF),
    sidebarBrandColor: Color(0xFF292548),
    sidebarLogoStart: Color(0xFF6C63FF),
    sidebarLogoEnd: Color(0xFF8B83FF),
    sidebarLogoColor: Color(0xFFFFFFFF),
    sidebarFootBorder: Color(0xFFECEAF5),
    sidebarFootText: Color(0xFF6E6B82),
    sidebarBadgeBg: Color(0xFF6C63FF),
    sidebarBadgeColor: Color(0xFFFFFFFF),
  );

  static AppTokens tokensFor(AppThemeId id) => switch (id) {
    AppThemeId.cleanBlue => cleanBlue,
    AppThemeId.warmSage => warmSage,
    AppThemeId.softLavender => softLavender,
  };

  /// Built themes, kept per id. Assembling one means building a full
  /// google_fonts text theme (13 styles) plus every component theme below —
  /// real work to redo on a root rebuild, and the result is immutable, so it
  /// is built once per skin and handed out after that.
  static final Map<AppThemeId, ThemeData> _cache = {};

  static ThemeData themeFor(AppThemeId id) =>
      _cache[id] ??= _buildTheme(id);

  static ThemeData _buildTheme(AppThemeId id) {
    final t = tokensFor(id);
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: t.bg,
      // Comfortable, platform-appropriate control density on every device.
      visualDensity: VisualDensity.adaptivePlatformDensity,
      splashFactory: InkSparkle.splashFactory,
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
        onPrimary: Colors.white,
        surface: t.white, // 'background' deprecated — surface replaces it
        onSurface: t.text,
        error: t.red,
        outline: t.border,
        outlineVariant: t.border2,
      ),
      // Real Inter (body) + Outfit (display) via google_fonts — previously the
      // theme referenced bare family strings that fell back to the default sans.
      textTheme: AppFont.textTheme(t.text, t.gray),
      iconTheme: IconThemeData(color: t.gray, size: 20),
      dividerTheme: DividerThemeData(color: t.border, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: t.white,
        foregroundColor: t.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: AppFont.display(
          TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: t.text,
            letterSpacing: -0.2,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: t.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.radius),
          side: BorderSide(color: t.border),
        ),
      ),
      // Premium form fields: filled white, soft slate border, a calm blue focus
      // ring, tidy label/hint/helper/error. This single block modernizes every
      // TextFormField / dropdown / date field across the whole app.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Color.lerp(t.white, t.bg2, 0.38),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        hintStyle: TextStyle(color: t.grayLt, fontSize: 14),
        labelStyle: TextStyle(color: t.gray, fontSize: 14),
        floatingLabelStyle: TextStyle(
          color: t.royal,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
        helperStyle: TextStyle(color: t.gray, fontSize: 12),
        errorStyle: TextStyle(
          color: t.red,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        prefixStyle: TextStyle(color: t.text, fontSize: 14),
        suffixStyle: TextStyle(color: t.gray, fontSize: 14),
        prefixIconColor: t.grayLt,
        suffixIconColor: t.grayLt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.radiusSm),
          borderSide: BorderSide(color: t.border2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.radiusSm),
          borderSide: BorderSide(color: t.border2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.radiusSm),
          borderSide: BorderSide(color: t.royal, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.radiusSm),
          borderSide: BorderSide(color: t.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.radiusSm),
          borderSide: BorderSide(color: t.red, width: 1.6),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.radiusSm),
          borderSide: BorderSide(color: t.border),
        ),
      ),
      // Enterprise data tables: quiet header band, generous rhythm, hairline
      // dividers. AppDataTable adds per-row hover + pagination on top.
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(t.bg2),
        headingRowHeight: 46,
        dataRowMinHeight: 52,
        dataRowMaxHeight: 60,
        // 28px between columns was airy enough that a wide table (the challan
        // ledger runs to eleven columns) spent ~100px on gaps alone and had to
        // scroll sideways on a laptop. 18 still separates the columns clearly
        // while letting the widest tables fit the page.
        columnSpacing: 16,
        horizontalMargin: 16,
        dividerThickness: 1,
        headingTextStyle: TextStyle(
          color: t.gray,
          fontWeight: FontWeight.w600,
          fontSize: 11.5,
          letterSpacing: 0.4,
        ),
        dataTextStyle: TextStyle(color: t.text, fontSize: 13),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: t.royal,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(t.radiusSm),
          ),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: t.royal,
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.radiusLg),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.radiusSm),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: t.royal,
        linearTrackColor: t.bg2,
        circularTrackColor: t.bg2,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: t.navy,
          borderRadius: BorderRadius.circular(t.radiusSm),
        ),
        textStyle: const TextStyle(color: Colors.white, fontSize: 12),
      ),
      extensions: [t],
    );
  }
}
