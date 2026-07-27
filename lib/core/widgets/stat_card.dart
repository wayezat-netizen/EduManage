import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'app_card.dart';

/// Dashboard KPI tile — icon badge, label, large value, optional growth badge,
/// caption and sparkline. Used across every role dashboard (attendance %,
/// revenue, student count, …).
///
/// Deliberately a light surface (white card, tinted accent) rather than a
/// full-bleed gradient: the dashboard reads premium/enterprise, and colour is
/// spent only on the icon, the growth badge and the sparkline.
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
  });

  final String label;
  final String value;
  final IconData icon;

  /// Accent colour for the icon badge + sparkline. Defaults to the brand blue.
  final Color? tint;
  final String? delta;
  final bool deltaPositive;

  /// Small line under the value, e.g. `vs last month`.
  final String? caption;

  /// Normalized 0..1 trend points for the decorative sparkline. Omit for none.
  final List<double>? sparkline;

  /// When set the whole card becomes tappable (e.g. to open the matching list).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final accent = tint ?? t.royal;
    final deltaColor = deltaPositive ? t.green : t.red;

    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      onTap: onTap,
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
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFont.display(
                    TextStyle(
                      color: t.text,
                      fontSize: 26,
                      height: 1.1,
                      letterSpacing: -0.6,
                      fontWeight: FontWeight.w800,
                      // Even digit widths so multi-digit KPIs stay optically
                      // aligned — the standard premium-dashboard number setting.
                      fontFeatures: const [FontFeature.tabularFigures()],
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
    );
  }
}

/// Lays a KPI row out so the tiles share the width evenly and reflow to fewer
/// columns as the viewport narrows — replacing the hand-rolled
/// `Row(Expanded, SizedBox(width: 16), …)` that overflowed on phones.
///
/// Column count is derived from the available width, so the same call site
/// works on a phone (1 up), a tablet (2 up) and a desktop (up to [maxColumns]).
class StatCardGrid extends StatelessWidget {
  const StatCardGrid({super.key, required this.children, this.maxColumns = 4});

  final List<Widget> children;
  final int maxColumns;

  @override
  Widget build(BuildContext context) {
    const gap = 16.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // ~250px is the narrowest a stat tile reads well at.
        var columns = (width / 250).floor().clamp(1, maxColumns);
        if (columns > children.length) columns = children.length;
        if (columns < 1) columns = 1;
        final tileWidth = (width - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children)
              SizedBox(width: tileWidth, child: child),
          ],
        );
      },
    );
  }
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
          colors: [
            color.withValues(alpha: 0.16),
            color.withValues(alpha: 0.0),
          ],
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
