import 'package:flutter/material.dart';

/// The premium-blue palette shared by the public portal screens
/// (welcome + login).
///
/// These screens sit OUTSIDE the signed-in app, so the portal owns its own
/// small set of colors rather than bending the app-wide [AppTokens]. The
/// values stay on the app's brand-blue hue family — [accent] IS the app's
/// `royal` (#2563EB) — so the portal and the signed-in shell read as one
/// product. Both screens read from here, so the two can never drift apart.
abstract final class PortalPalette {
  /// Deep navy-blue chrome — the branding/hero side, top to bottom.
  static const Color panelTop = Color(0xFF1E3C7B);
  static const Color panelMid = Color(0xFF16305F);
  static const Color panelBottom = Color(0xFF0E2247);

  /// Primary action color, plus its lighter partner for gradients and glows.
  static const Color accent = Color(0xFF2563EB);
  static const Color accentLight = Color(0xFF60A5FA);

  /// Text on light surfaces — navy ink, cool grey for secondary copy.
  static const Color ink = Color(0xFF13234A);
  static const Color muted = Color(0xFF64748B);

  /// The faint blue-tinted surface that carries forms and cards.
  static const Color surface = Color(0xFFF3F6FC);

  /// Hairline border for fields, dividers and resting cards.
  static const Color fieldBorder = Color(0xFFDFE7F3);
}
