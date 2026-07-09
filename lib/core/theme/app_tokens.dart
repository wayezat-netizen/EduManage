/// Design tokens as a [ThemeExtension] — the single source of truth for color,
/// radius, and shadow across all three themes.
///
/// These mirror the CSS custom properties from the HTML prototype so widgets
/// read `Theme.of(context).extension<AppTokens>()` instead of hard-coding
/// colors. One widget kit + these tokens = three themes with zero per-widget
/// branching.
library;

import 'package:flutter/material.dart';

@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.navy,
    required this.royal,
    required this.royalLight,
    required this.gold,
    required this.bg,
    required this.bg2,
    required this.surface,
    required this.text,
    required this.gray,
    required this.border,
    required this.green,
    required this.greenLt,
    required this.red,
    required this.redLt,
    required this.amber,
    required this.amberLt,
    required this.sidebarBg,
    required this.sidebarActiveBg,
    required this.sidebarActiveColor,
    required this.radius,
    required this.radiusSm,
    required this.radiusLg,
    required this.shadowMd,
  });

  final Color navy;
  final Color royal;
  final Color royalLight;
  final Color gold;
  final Color bg;
  final Color bg2;
  final Color surface;
  final Color text;
  final Color gray;
  final Color border;
  final Color green;
  final Color greenLt;
  final Color red;
  final Color redLt;
  final Color amber;
  final Color amberLt;
  final Color sidebarBg;
  final Color sidebarActiveBg;
  final Color sidebarActiveColor;
  final double radius;
  final double radiusSm;
  final double radiusLg;
  final List<BoxShadow> shadowMd;

  @override
  AppTokens copyWith({
    Color? navy,
    Color? royal,
    Color? royalLight,
    Color? gold,
    Color? bg,
    Color? bg2,
    Color? surface,
    Color? text,
    Color? gray,
    Color? border,
    Color? green,
    Color? greenLt,
    Color? red,
    Color? redLt,
    Color? amber,
    Color? amberLt,
    Color? sidebarBg,
    Color? sidebarActiveBg,
    Color? sidebarActiveColor,
    double? radius,
    double? radiusSm,
    double? radiusLg,
    List<BoxShadow>? shadowMd,
  }) {
    return AppTokens(
      navy: navy ?? this.navy,
      royal: royal ?? this.royal,
      royalLight: royalLight ?? this.royalLight,
      gold: gold ?? this.gold,
      bg: bg ?? this.bg,
      bg2: bg2 ?? this.bg2,
      surface: surface ?? this.surface,
      text: text ?? this.text,
      gray: gray ?? this.gray,
      border: border ?? this.border,
      green: green ?? this.green,
      greenLt: greenLt ?? this.greenLt,
      red: red ?? this.red,
      redLt: redLt ?? this.redLt,
      amber: amber ?? this.amber,
      amberLt: amberLt ?? this.amberLt,
      sidebarBg: sidebarBg ?? this.sidebarBg,
      sidebarActiveBg: sidebarActiveBg ?? this.sidebarActiveBg,
      sidebarActiveColor: sidebarActiveColor ?? this.sidebarActiveColor,
      radius: radius ?? this.radius,
      radiusSm: radiusSm ?? this.radiusSm,
      radiusLg: radiusLg ?? this.radiusLg,
      shadowMd: shadowMd ?? this.shadowMd,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      navy: Color.lerp(navy, other.navy, t)!,
      royal: Color.lerp(royal, other.royal, t)!,
      royalLight: Color.lerp(royalLight, other.royalLight, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      bg: Color.lerp(bg, other.bg, t)!,
      bg2: Color.lerp(bg2, other.bg2, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      text: Color.lerp(text, other.text, t)!,
      gray: Color.lerp(gray, other.gray, t)!,
      border: Color.lerp(border, other.border, t)!,
      green: Color.lerp(green, other.green, t)!,
      greenLt: Color.lerp(greenLt, other.greenLt, t)!,
      red: Color.lerp(red, other.red, t)!,
      redLt: Color.lerp(redLt, other.redLt, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      amberLt: Color.lerp(amberLt, other.amberLt, t)!,
      sidebarBg: Color.lerp(sidebarBg, other.sidebarBg, t)!,
      sidebarActiveBg: Color.lerp(sidebarActiveBg, other.sidebarActiveBg, t)!,
      sidebarActiveColor:
          Color.lerp(sidebarActiveColor, other.sidebarActiveColor, t)!,
      radius: lerpDouble(radius, other.radius, t),
      radiusSm: lerpDouble(radiusSm, other.radiusSm, t),
      radiusLg: lerpDouble(radiusLg, other.radiusLg, t),
      shadowMd: t < 0.5 ? shadowMd : other.shadowMd,
    );
  }

  static double lerpDouble(double a, double b, double t) => a + (b - a) * t;
}
