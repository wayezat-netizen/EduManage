import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'app_card.dart';

const double _kAccentBarHeight = 3.5;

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
    bool? showChevron,
  }) : showChevron = showChevron ?? onTap != null;

  final String label;
  final String value;
  final IconData icon;
  final Color? tint;
  final String? delta;
  final bool deltaPositive;
  final String? caption;
  final List<double>? sparkline;
  final VoidCallback? onTap;
  final bool bold;
  /// A chevron only advertises an available drill-down. Static KPI cards must
  /// not look tappable, particularly on a phone where that affordance is easy
  /// to mistake for navigation.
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
              Positioned.fill(
                child: CustomPaint(painter: _WavePainter(accent)),
              ),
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
    final deep = Color.lerp(accent, const Color(0xFF0B1533), 0.42)!;
    // Compact sizing kicks in below 420px viewport width so a 2-per-row KPI
    // tile on a phone doesn't try to fit desktop-sized text/padding.
    final compact = MediaQuery.sizeOf(context).width < 420;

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
        borderRadius: BorderRadius.circular(compact ? 14 : 20),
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
            padding: EdgeInsets.fromLTRB(
              compact ? 12 : 18,
              (compact ? 10 : 16) + _kAccentBarHeight,
              compact ? 12 : 18,
              compact ? 12 : 16,
            ),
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
                          fontSize: compact ? 11 : 13,
                          height: 1.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: compact ? 26 : 36,
                      height: compact ? 26 : 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(compact ? 8 : 11),
                      ),
                      child: Icon(c.icon, color: Colors.white, size: compact ? 13 : 18),
                    ),
                  ],
                ),
                SizedBox(height: compact ? 8 : 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: _CountUpValue(
                        c.value,
                        style: AppFont.display(
                          TextStyle(
                            color: Colors.white,
                            fontSize: compact ? 19 : 30,
                            height: 1.05,
                            letterSpacing: -0.6,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    if (c.delta != null && !compact) ...[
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
                  SizedBox(height: compact ? 2 : 4),
                  Text(
                    c.caption!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.66),
                      fontSize: compact ? 10 : 11.5,
                    ),
                  ),
                ],
                if (c.sparkline != null && c.sparkline!.length > 1 && !compact) ...[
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

class StatCardGrid extends StatelessWidget {
  const StatCardGrid({super.key, required this.children, this.maxColumns = 4});

  final List<Widget> children;
  final int maxColumns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final gap = width < 400 ? 12.0 : 16.0;
        // Keep KPI cards in the same two-column phone/tablet arrangement as
        // the Subjects catalogue. Desktop retains its existing full layout.
        var columns = width >= 900 ? maxColumns : 2;
        if (columns > children.length) columns = children.length;
        if (columns < 1) columns = 1;
        final tileWidth = (width - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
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

class _WavePainter extends CustomPainter {
  const _WavePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final back = Path()
      ..moveTo(w * 0.42, h)
      ..cubicTo(w * 0.58, h * 0.72, w * 0.74, h * 0.98, w * 0.90, h * 0.68)
      ..cubicTo(w * 1.02, h * 0.48, w * 1.02, h * 0.30, w, h * 0.10)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(back, Paint()..color = color.withValues(alpha: 0.06));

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

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter(this.points, this.color);

  final List<double> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final dx = size.width / (points.length - 1);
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
