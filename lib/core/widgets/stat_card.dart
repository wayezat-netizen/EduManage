import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'app_card.dart';

/// Height of the accent bar drawn across the top edge of a [StatCard].
const double _kAccentBarHeight = 3.5;

/// A KPI value that counts up to its number on first paint (and animates
/// between values afterwards), so a screen full of stat cards arrives with the
/// same life as the dashboard's charts instead of snapping into place.
///
/// Only the numeric run inside the string is animated — `PKR 1,240` keeps its
/// prefix, `87%` keeps its suffix, and a non-numeric value ("—", "N/A") is
/// rendered as plain text.
class _CountUpValue extends StatelessWidget {
  const _CountUpValue(this.value, {required this.style});

  final String value;
  final TextStyle style;

  static final _number = RegExp(r'^(.*?)(\d[\d,]*(?:\.\d+)?)(.*)$');

  @override
  Widget build(BuildContext context) {
    Widget text(String s) =>
        Text(s, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);

    final match = _number.firstMatch(value);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (match == null || reduceMotion) return text(value);

    final digits = match.group(2)!;
    final target = double.tryParse(digits.replaceAll(',', ''));
    if (target == null) return text(value);

    final prefix = match.group(1)!;
    final suffix = match.group(3)!;
    final decimals = digits.contains('.') ? digits.split('.').last.length : 0;
    final grouped = digits.contains(',');

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: target),
      duration: const Duration(milliseconds: 850),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) =>
          text('$prefix${_format(v, decimals, grouped)}$suffix'),
    );
  }

  static String _format(double v, int decimals, bool grouped) {
    final fixed = v.toStringAsFixed(decimals);
    if (!grouped) return fixed;
    final parts = fixed.split('.');
    final whole = parts.first;
    final buf = StringBuffer();
    for (var i = 0; i < whole.length; i++) {
      if (i > 0 && (whole.length - i) % 3 == 0) buf.write(',');
      buf.write(whole[i]);
    }
    return parts.length > 1 ? '$buf.${parts[1]}' : buf.toString();
  }
}

/// Dashboard KPI tile — icon badge, label, large value, optional growth badge,
/// caption and sparkline. Used across every role dashboard (attendance %,
/// revenue, student count, …).
///
/// Two surfaces:
/// * default — light card, tinted accent, colour spent only on the icon, the
///   growth badge, a soft decorative wave in the corner, a top accent bar,
///   and the sparkline. Reads premium/enterprise.
/// * [bold] — full-bleed tinted gradient with white content and a glow. Used
///   on the admin front page, where the KPI row is the hero of the screen.
///   Opt-in per call site so the quieter dashboards are unaffected.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.tint,
    this.delta,
    this.deltaPositive = true,
    this.caption,
    this.sparkline,
    this.onTap,
    this.bold = false,
    this.showChevron = true,
  });

  final String label;
  final String value;
  final IconData icon;

  /// Accent colour for the icon badge, top bar, wave, chevron + sparkline.
  /// Defaults to the brand blue.
  final Color? tint;
  final String? delta;
  final bool deltaPositive;

  /// Small line under the value, e.g. `vs last month`.
  final String? caption;

  /// Normalized 0..1 trend points for the decorative sparkline. Omit for none.
  final List<double>? sparkline;

  /// When set the whole card becomes tappable (e.g. to open the matching list).
  final VoidCallback? onTap;

  /// Full-bleed gradient surface with white content (see the class doc).
  final bool bold;

  /// Shows the small top-right chevron on the default (non-bold) surface.
  /// Purely decorative unless [onTap] is set, in which case it hints the
  /// card is tappable.
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final accent = tint ?? t.royal;
    if (bold) return _BoldStatCard(card: this, accent: accent, tokens: t);

    final deltaColor = deltaPositive ? t.green : t.red;

    return Transform.scale(
      scale: 0.99,
      child: AppCard(
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(t.radiusLg),
          child: Stack(
            children: [
              // Soft decorative wave bleeding off the bottom-right corner —
              // tinted to the card's accent so it reads as a family with the
              // icon badge rather than a separate decoration.
              Positioned.fill(
                child: CustomPaint(painter: _WavePainter(accent)),
              ),
              // Accent bar across the top edge (previously a left-edge
              // stripe). The ClipRRect above rounds its top corners for us.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(height: _kAccentBarHeight, color: accent),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  18,
                  16 + _kAccentBarHeight,
                  18,
                  14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(icon, color: accent, size: 19),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: t.text,
                              fontSize: 13,
                              height: 1.2,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (showChevron) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: t.grayLt,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: _CountUpValue(
                            value,
                            style: AppFont.display(
                              TextStyle(
                                color: t.text,
                                fontSize: 26,
                                height: 1.1,
                                letterSpacing: -0.6,
                                fontWeight: FontWeight.w800,
                                // Even digit widths so multi-digit KPIs stay
                                // optically aligned — the standard
                                // premium-dashboard number setting.
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (delta != null) ...[
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: deltaColor.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  deltaPositive
                                      ? Icons.arrow_upward_rounded
                                      : Icons.arrow_downward_rounded,
                                  color: deltaColor,
                                  size: 12,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  delta!,
                                  style: TextStyle(
                                    color: deltaColor,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (caption != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        caption!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: t.gray, fontSize: 11.5),
                      ),
                    ],
                    if (sparkline != null && sparkline!.length > 1) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 26,
                        child: CustomPaint(
                          painter: _SparklinePainter(sparkline!, accent),
                          size: Size.infinite,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The [StatCard.bold] surface: a tinted gradient slab with white content, a
/// coloured glow and a decorative disc bleeding off the top-right corner.
/// Hovering lifts it and deepens the glow.
class _BoldStatCard extends StatefulWidget {
  const _BoldStatCard({
    required this.card,
    required this.accent,
    required this.tokens,
  });

  final StatCard card;
  final Color accent;
  final AppTokens tokens;

  @override
  State<_BoldStatCard> createState() => _BoldStatCardState();
}

class _BoldStatCardState extends State<_BoldStatCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.card;
    final accent = widget.accent;
    // Deepen the accent for the far end of the gradient so the slab has a
    // direction of light instead of reading as one flat block of colour.
    final deep = Color.lerp(accent, const Color(0xFF0B1533), 0.42)!;

    final tile = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      transform: _hovered
          ? (Matrix4.identity()..translateByDouble(0.0, -4.0, 0.0, 1.0))
          : Matrix4.identity(),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accent, deep],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: _hovered ? 0.42 : 0.28),
            blurRadius: _hovered ? 30 : 22,
            offset: Offset(0, _hovered ? 16 : 10),
            spreadRadius: -8,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Decorative disc, bled off the corner.
          Positioned(
            top: -46,
            right: -30,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          // Thin light top edge so the bold surface echoes the same
          // top-accent language as the default card (a solid accent colour
          // would be invisible against the gradient, so this uses white).
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: _kAccentBarHeight,
              color: Colors.white.withValues(alpha: 0.35),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(18, 16 + _kAccentBarHeight, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        c.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.86),
                          fontSize: 13,
                          height: 1.25,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(c.icon, color: Colors.white, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: _CountUpValue(
                        c.value,
                        style: AppFont.display(
                          const TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            height: 1.05,
                            letterSpacing: -0.8,
                            fontWeight: FontWeight.w800,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    if (c.delta != null) ...[
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              c.deltaPositive
                                  ? Icons.arrow_upward_rounded
                                  : Icons.arrow_downward_rounded,
                              color: Colors.white,
                              size: 12,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              c.delta!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                if (c.caption != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    c.caption!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.66),
                      fontSize: 11.5,
                    ),
                  ),
                ],
                if (c.sparkline != null && c.sparkline!.length > 1) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 26,
                    child: CustomPaint(
                      painter: _SparklinePainter(c.sparkline!, Colors.white),
                      size: Size.infinite,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    return MouseRegion(
      cursor: c.onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(onTap: c.onTap, child: tile),
    );
  }
}

/// Lays a KPI row out so the tiles share the width evenly and reflow to fewer
/// columns as the viewport narrows — replacing the hand-rolled
/// `Row(Expanded, SizedBox(width: 16), …)` that overflowed on phones.
///
/// Column count is derived from the available width, so the same call site
/// works on a phone (1 up), a small tablet (2 up), a tablet (3 up) and a
/// desktop (up to [maxColumns]).
class StatCardGrid extends StatelessWidget {
  const StatCardGrid({super.key, required this.children, this.maxColumns = 4});

  final List<Widget> children;
  final int maxColumns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // Tighter gap on phones so tiles don't feel cramped against the
        // reduced side padding most phone layouts use.
        final gap = width < 400 ? 12.0 : 16.0;
        // ~250px is the narrowest a stat tile reads well at — this alone
        // makes the grid go 1-up on phones, 2-up on small tablets and up to
        // maxColumns on wider screens, with no manual breakpoints needed.
        var columns = (width / 250).floor().clamp(1, maxColumns);
        if (columns > children.length) columns = children.length;
        if (columns < 1) columns = 1;
        final tileWidth = (width - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            // Each tile is its own raster layer. A stat tile is a blurred
            // shadow over a CustomPaint, and re-rasterizing a grid of them on
            // every frame is what makes a scrolling page of KPIs feel heavy —
            // the same lift that fixed scroll lag on the form card.
            for (final child in children)
              RepaintBoundary(
                child: SizedBox(width: tileWidth, child: child),
              ),
          ],
        );
      },
    );
  }
}

/// Faint two-layer wave bleeding off the bottom-right corner of a default
/// [StatCard] — tinted to the card's accent at very low opacity so it reads
/// as texture, never competing with the number/label above it.
class _WavePainter extends CustomPainter {
  const _WavePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Back layer — lower, wider curve.
    final back = Path()
      ..moveTo(w * 0.42, h)
      ..cubicTo(w * 0.58, h * 0.72, w * 0.74, h * 0.98, w * 0.90, h * 0.68)
      ..cubicTo(w * 1.02, h * 0.48, w * 1.02, h * 0.30, w, h * 0.10)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(back, Paint()..color = color.withValues(alpha: 0.06));

    // Front layer — tighter curve, slightly darker, sits closer to the corner.
    final front = Path()
      ..moveTo(w * 0.62, h)
      ..cubicTo(w * 0.74, h * 0.80, w * 0.86, h * 1.02, w * 0.96, h * 0.78)
      ..cubicTo(w * 1.02, h * 0.62, w * 1.02, h * 0.46, w, h * 0.30)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(front, Paint()..color = color.withValues(alpha: 0.09));
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.color != color;
}

/// Draws a smooth accent line with a soft fade beneath it, from normalized
/// 0..1 points.
class _SparklinePainter extends CustomPainter {
  const _SparklinePainter(this.points, this.color);

  final List<double> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final dx = size.width / (points.length - 1);
    // Inset the curve slightly so the stroke never clips at the top/bottom.
    Offset at(int i) => Offset(
      dx * i,
      size.height - 2 - (points[i].clamp(0, 1)) * (size.height - 4),
    );

    final line = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < points.length; i++) {
      final prev = at(i - 1);
      final curr = at(i);
      final midX = (prev.dx + curr.dx) / 2;
      line.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
    }

    final fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.16), color.withValues(alpha: 0.0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.points != points || old.color != color;
}
