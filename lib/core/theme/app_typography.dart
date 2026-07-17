import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// The single typography system for EduManage.
///
/// Body/UI text is **Inter**; display + headings are **Outfit**. Both are
/// loaded through `google_fonts` so the intended faces actually render — the
/// theme previously referenced bare `'Inter'`/`'Outfit'` family strings that
/// were never registered and silently fell back to the platform default sans.
///
/// Use [AppFont.display] anywhere a widget needs the display face inline (KPI
/// numbers, card titles). Everything else should read from the Material
/// [TextTheme] built by [AppFont.textTheme] so sizes/weights stay on one ramp.
abstract final class AppFont {
  /// Wrap a [TextStyle] in the Outfit display face.
  static TextStyle display(TextStyle style) =>
      GoogleFonts.outfit(textStyle: style);

  /// Wrap a [TextStyle] in the Inter UI face.
  static TextStyle sans(TextStyle style) => GoogleFonts.inter(textStyle: style);

  /// The full type ramp. [ink] is the primary text color, [muted] the
  /// secondary — so headings and captions land on-theme in every skin.
  static TextTheme textTheme(Color ink, Color muted) {
    final inter = GoogleFonts.interTextTheme();
    TextStyle d(
      double size,
      FontWeight w,
      double ls, {
      double h = 1.15,
      Color? c,
    }) => GoogleFonts.outfit(
      textStyle: TextStyle(
        fontSize: size,
        fontWeight: w,
        letterSpacing: ls,
        height: h,
        color: c ?? ink,
      ),
    );

    return inter.copyWith(
      // Display / hero numbers
      displayLarge: d(34, FontWeight.w800, -0.6, h: 1.08),
      displayMedium: d(28, FontWeight.w800, -0.5, h: 1.1),
      displaySmall: d(24, FontWeight.w700, -0.4, h: 1.12),
      // Section + page headings
      headlineLarge: d(24, FontWeight.w700, -0.4, h: 1.15),
      headlineMedium: d(20, FontWeight.w700, -0.3, h: 1.2),
      headlineSmall: d(18, FontWeight.w700, -0.2, h: 1.25),
      // Card / control titles
      titleLarge: d(17, FontWeight.w700, -0.2, h: 1.25),
      titleMedium: inter.titleMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: ink,
        letterSpacing: -0.1,
      ),
      titleSmall: inter.titleSmall?.copyWith(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
      // Body
      bodyLarge: inter.bodyLarge?.copyWith(
        fontSize: 15,
        color: ink,
        height: 1.5,
      ),
      bodyMedium: inter.bodyMedium?.copyWith(
        fontSize: 14,
        color: ink,
        height: 1.5,
      ),
      bodySmall: inter.bodySmall?.copyWith(
        fontSize: 12.5,
        color: muted,
        height: 1.45,
      ),
      // Buttons / labels
      labelLarge: inter.labelLarge?.copyWith(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: ink,
        letterSpacing: 0,
      ),
      labelMedium: inter.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: muted,
        letterSpacing: 0.2,
      ),
      labelSmall: inter.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: muted,
        letterSpacing: 0.6,
      ),
    );
  }
}
