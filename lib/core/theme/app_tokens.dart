import 'package:flutter/material.dart';

/// EduManage design tokens — one instance per [AppThemeId], values sourced
/// 1:1 from the EduManage HTML prototype's CSS custom properties.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.navy,
    required this.navyDeep,
    required this.navyMid,
    required this.royal,
    required this.royalLight,
    required this.royalHover,
    required this.gold,
    required this.goldLight,
    required this.goldDark,
    required this.goldGlow,
    required this.bg,
    required this.bg2,
    required this.white,
    required this.surface,
    required this.text,
    required this.gray,
    required this.grayLt,
    required this.border,
    required this.border2,
    required this.green,
    required this.greenLt,
    required this.red,
    required this.redLt,
    required this.amber,
    required this.amberLt,
    required this.blueLt,
    required this.violet,
    required this.violetLt,
    required this.radius,
    required this.radiusSm,
    required this.radiusLg,
    required this.shadow,
    required this.shadowMd,
    required this.shadowLg,
    required this.sidebarBg,
    required this.sidebarGradient,
    required this.sidebarBorder,
    required this.sidebarText,
    required this.sidebarTextLt,
    required this.sidebarHover,
    required this.sidebarActiveBg,
    required this.sidebarActiveColor,
    required this.sidebarActiveBar,
    required this.sidebarBrandColor,
    required this.sidebarLogoStart,
    required this.sidebarLogoEnd,
    required this.sidebarLogoColor,
    required this.sidebarFootBorder,
    required this.sidebarFootText,
    required this.sidebarBadgeBg,
    required this.sidebarBadgeColor,
  });

  final Color navy;
  final Color navyDeep;
  final Color navyMid;
  final Color royal;
  final Color royalLight;
  final Color royalHover;
  final Color gold;
  final Color goldLight;
  final Color goldDark;
  final Color goldGlow;

  final Color bg;
  final Color bg2;
  final Color white;
  final Color surface;

  final Color text;
  final Color gray;
  final Color grayLt;

  final Color border;
  final Color border2;

  final Color green;
  final Color greenLt;
  final Color red;
  final Color redLt;
  final Color amber;
  final Color amberLt;
  final Color blueLt;
  final Color violet;
  final Color violetLt;

  /// Deterministic backgrounds for [Avatar.forName] initials avatars.
  List<Color> get avatarPalette => [royal, navy, green, amber, red];

  /// Ordered categorical colors for multi-series charts (donut segments, etc).
  List<Color> get chartSeries => [royal, green, amber, red, navyMid];

  /// Light→brand accent gradient for bold surfaces (KPI cards, primary CTAs).
  List<Color> get accentGradient => [royalLight, royalHover];

  /// Deeper variant for colored feature cards / hero surfaces.
  List<Color> get accentGradientDeep => [royal, royalHover];

  // ---- KPI/stat-card gradients (top-left → bottom-right) ----
  // Toned down on purpose: everything sits closer to the navy/blue family,
  // with green/amber desaturated so the dashboard reads calm, not carnival.
  // `green` stays for money/fees surfaces (the one deliberate accent).
  static Color _lighten(Color c, [double amt = 0.14]) =>
      Color.lerp(c, const Color(0xFFFFFFFF), amt)!;
  static Color _darken(Color c, [double amt = 0.14]) =>
      Color.lerp(c, const Color(0xFF000000), amt)!;

  /// Blends a color toward a neutral slate to cut saturation without
  /// changing its hue family — this is what makes cards feel "muted".
  static Color _mute(Color c, [double amt = 0.32]) =>
      Color.lerp(c, const Color(0xFF64748B), amt)!;

  /// Primary — brand blue, unchanged (this is the "lead" hue everything
  /// else should feel related to).
  List<Color> get gradientBlue => [royalLight, royalHover];

  /// Was purple/violet — now a muted navy-slate so it reads as a *shade*
  /// of the brand rather than a competing color.
  List<Color> get gradientViolet => [
    _lighten(_mute(violet, 0.34), 0.10),
    _darken(_mute(violet, 0.34), 0.08),
  ];

  /// Softer green — still clearly "money/positive" but less neon.
  List<Color> get gradientGreen => [
    _lighten(_mute(green, 0.12), 0.10),
    _darken(_mute(green, 0.12), 0.08),
  ];

  /// Softer amber — warm accent without the traffic-light yellow.
  List<Color> get gradientAmber => [
    _lighten(_mute(amber, 0.20), 0.14),
    _mute(amber, 0.18),
  ];

  /// Deep hero gradient for the dark "feature" cards (Transport strip, etc.):
  /// navy → brand blue, matching the mockup's deep-corner treatment.
  List<Color> get featureGradient => [navyDeep, royalHover];

  final double radius;
  final double radiusSm;
  final double radiusLg;

  final List<BoxShadow> shadow;
  final List<BoxShadow> shadowMd;
  final List<BoxShadow> shadowLg;

  /// Flat fallback color (used anywhere a single `Color` is required, e.g.
  /// status bar tinting). For the actual sidebar panel background, prefer
  /// [sidebarGradient] — apply it as
  /// `LinearGradient(colors: t.sidebarGradient, begin: Alignment.topCenter, end: Alignment.bottomCenter)`
  /// on the sidebar shell's `BoxDecoration`.
  final Color sidebarBg;

  /// Top → bottom gradient stops for the sidebar panel (dark at the top,
  /// lighter toward the bottom). Always at least 2 colors.
  final List<Color> sidebarGradient;

  final Color sidebarBorder;
  final Color sidebarText;
  final Color sidebarTextLt;
  final Color sidebarHover;
  final Color sidebarActiveBg;
  final Color sidebarActiveColor;
  final Color sidebarActiveBar;
  final Color sidebarBrandColor;
  final Color sidebarLogoStart;
  final Color sidebarLogoEnd;
  final Color sidebarLogoColor;
  final Color sidebarFootBorder;
  final Color sidebarFootText;
  final Color sidebarBadgeBg;
  final Color sidebarBadgeColor;

  @override
  AppTokens copyWith({
    Color? navy,
    Color? navyDeep,
    Color? navyMid,
    Color? royal,
    Color? royalLight,
    Color? royalHover,
    Color? gold,
    Color? goldLight,
    Color? goldDark,
    Color? goldGlow,
    Color? bg,
    Color? bg2,
    Color? white,
    Color? surface,
    Color? text,
    Color? gray,
    Color? grayLt,
    Color? border,
    Color? border2,
    Color? green,
    Color? greenLt,
    Color? red,
    Color? redLt,
    Color? amber,
    Color? amberLt,
    Color? blueLt,
    Color? violet,
    Color? violetLt,
    double? radius,
    double? radiusSm,
    double? radiusLg,
    List<BoxShadow>? shadow,
    List<BoxShadow>? shadowMd,
    List<BoxShadow>? shadowLg,
    Color? sidebarBg,
    List<Color>? sidebarGradient,
    Color? sidebarBorder,
    Color? sidebarText,
    Color? sidebarTextLt,
    Color? sidebarHover,
    Color? sidebarActiveBg,
    Color? sidebarActiveColor,
    Color? sidebarActiveBar,
    Color? sidebarBrandColor,
    Color? sidebarLogoStart,
    Color? sidebarLogoEnd,
    Color? sidebarLogoColor,
    Color? sidebarFootBorder,
    Color? sidebarFootText,
    Color? sidebarBadgeBg,
    Color? sidebarBadgeColor,
  }) {
    return AppTokens(
      navy: navy ?? this.navy,
      navyDeep: navyDeep ?? this.navyDeep,
      navyMid: navyMid ?? this.navyMid,
      royal: royal ?? this.royal,
      royalLight: royalLight ?? this.royalLight,
      royalHover: royalHover ?? this.royalHover,
      gold: gold ?? this.gold,
      goldLight: goldLight ?? this.goldLight,
      goldDark: goldDark ?? this.goldDark,
      goldGlow: goldGlow ?? this.goldGlow,
      bg: bg ?? this.bg,
      bg2: bg2 ?? this.bg2,
      white: white ?? this.white,
      surface: surface ?? this.surface,
      text: text ?? this.text,
      gray: gray ?? this.gray,
      grayLt: grayLt ?? this.grayLt,
      border: border ?? this.border,
      border2: border2 ?? this.border2,
      green: green ?? this.green,
      greenLt: greenLt ?? this.greenLt,
      red: red ?? this.red,
      redLt: redLt ?? this.redLt,
      amber: amber ?? this.amber,
      amberLt: amberLt ?? this.amberLt,
      blueLt: blueLt ?? this.blueLt,
      violet: violet ?? this.violet,
      violetLt: violetLt ?? this.violetLt,
      radius: radius ?? this.radius,
      radiusSm: radiusSm ?? this.radiusSm,
      radiusLg: radiusLg ?? this.radiusLg,
      shadow: shadow ?? this.shadow,
      shadowMd: shadowMd ?? this.shadowMd,
      shadowLg: shadowLg ?? this.shadowLg,
      sidebarBg: sidebarBg ?? this.sidebarBg,
      sidebarGradient: sidebarGradient ?? this.sidebarGradient,
      sidebarBorder: sidebarBorder ?? this.sidebarBorder,
      sidebarText: sidebarText ?? this.sidebarText,
      sidebarTextLt: sidebarTextLt ?? this.sidebarTextLt,
      sidebarHover: sidebarHover ?? this.sidebarHover,
      sidebarActiveBg: sidebarActiveBg ?? this.sidebarActiveBg,
      sidebarActiveColor: sidebarActiveColor ?? this.sidebarActiveColor,
      sidebarActiveBar: sidebarActiveBar ?? this.sidebarActiveBar,
      sidebarBrandColor: sidebarBrandColor ?? this.sidebarBrandColor,
      sidebarLogoStart: sidebarLogoStart ?? this.sidebarLogoStart,
      sidebarLogoEnd: sidebarLogoEnd ?? this.sidebarLogoEnd,
      sidebarLogoColor: sidebarLogoColor ?? this.sidebarLogoColor,
      sidebarFootBorder: sidebarFootBorder ?? this.sidebarFootBorder,
      sidebarFootText: sidebarFootText ?? this.sidebarFootText,
      sidebarBadgeBg: sidebarBadgeBg ?? this.sidebarBadgeBg,
      sidebarBadgeColor: sidebarBadgeColor ?? this.sidebarBadgeColor,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    List<Color> cList(List<Color> a, List<Color> b) {
      final len = a.length < b.length ? a.length : b.length;
      return [for (var i = 0; i < len; i++) c(a[i], b[i])];
    }

    return AppTokens(
      navy: c(navy, other.navy),
      navyDeep: c(navyDeep, other.navyDeep),
      navyMid: c(navyMid, other.navyMid),
      royal: c(royal, other.royal),
      royalLight: c(royalLight, other.royalLight),
      royalHover: c(royalHover, other.royalHover),
      gold: c(gold, other.gold),
      goldLight: c(goldLight, other.goldLight),
      goldDark: c(goldDark, other.goldDark),
      goldGlow: c(goldGlow, other.goldGlow),
      bg: c(bg, other.bg),
      bg2: c(bg2, other.bg2),
      white: c(white, other.white),
      surface: c(surface, other.surface),
      text: c(text, other.text),
      gray: c(gray, other.gray),
      grayLt: c(grayLt, other.grayLt),
      border: c(border, other.border),
      border2: c(border2, other.border2),
      green: c(green, other.green),
      greenLt: c(greenLt, other.greenLt),
      red: c(red, other.red),
      redLt: c(redLt, other.redLt),
      amber: c(amber, other.amber),
      amberLt: c(amberLt, other.amberLt),
      blueLt: c(blueLt, other.blueLt),
      violet: c(violet, other.violet),
      violetLt: c(violetLt, other.violetLt),
      radius: radius,
      radiusSm: radiusSm,
      radiusLg: radiusLg,
      shadow: shadow,
      shadowMd: shadowMd,
      shadowLg: shadowLg,
      sidebarBg: c(sidebarBg, other.sidebarBg),
      sidebarGradient: cList(sidebarGradient, other.sidebarGradient),
      sidebarBorder: c(sidebarBorder, other.sidebarBorder),
      sidebarText: c(sidebarText, other.sidebarText),
      sidebarTextLt: c(sidebarTextLt, other.sidebarTextLt),
      sidebarHover: c(sidebarHover, other.sidebarHover),
      sidebarActiveBg: c(sidebarActiveBg, other.sidebarActiveBg),
      sidebarActiveColor: c(sidebarActiveColor, other.sidebarActiveColor),
      sidebarActiveBar: c(sidebarActiveBar, other.sidebarActiveBar),
      sidebarBrandColor: c(sidebarBrandColor, other.sidebarBrandColor),
      sidebarLogoStart: c(sidebarLogoStart, other.sidebarLogoStart),
      sidebarLogoEnd: c(sidebarLogoEnd, other.sidebarLogoEnd),
      sidebarLogoColor: c(sidebarLogoColor, other.sidebarLogoColor),
      sidebarFootBorder: c(sidebarFootBorder, other.sidebarFootBorder),
      sidebarFootText: c(sidebarFootText, other.sidebarFootText),
      sidebarBadgeBg: c(sidebarBadgeBg, other.sidebarBadgeBg),
      sidebarBadgeColor: c(sidebarBadgeColor, other.sidebarBadgeColor),
    );
  }
}
