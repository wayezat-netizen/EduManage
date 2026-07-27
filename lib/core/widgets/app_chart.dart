import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// One point on an [AppAreaLineChart] — an x-axis label plus its value.
class ChartPoint {
  const ChartPoint(this.label, this.value);

  final String label;
  final double value;
}

/// A gradient-filled area/line chart (the dashboard's "Fee Collection" card
/// shape): a solid tinted [primary] series with a gradient fill underneath,
/// an optional faint dashed [secondary] reference series, horizontal
/// gridlines only, and an emphasized final point.
class AppAreaLineChart extends StatelessWidget {
  const AppAreaLineChart({
    super.key,
    required this.primary,
    this.secondary,
    this.valueFormatter,
    this.height = 240,
  });

  final List<ChartPoint> primary;
  final List<ChartPoint>? secondary;
  final String Function(double)? valueFormatter;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final fmt = valueFormatter ?? (v) => v.toStringAsFixed(0);

    final primarySpots = [
      for (var i = 0; i < primary.length; i++)
        FlSpot(i.toDouble(), primary[i].value),
    ];
    final secondarySpots = secondary == null
        ? null
        : [
            for (var i = 0; i < secondary!.length; i++)
              FlSpot(i.toDouble(), secondary![i].value),
          ];

    final allValues = [
      ...primary.map((p) => p.value),
      if (secondary != null) ...secondary!.map((p) => p.value),
    ];
    final peak = allValues.isEmpty
        ? 1.0
        : allValues.reduce((a, b) => a > b ? a : b);
    // Modest headroom so the series fills the plot area instead of hugging the
    // bottom with a big empty band above it.
    final maxY = peak <= 0 ? 1.0 : peak * 1.08;

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: maxY,
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: t.border, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 22,
                getTitlesWidget: (value, meta) {
                  final i = value.round();
                  if (i < 0 || i >= primary.length) {
                    return const SizedBox.shrink();
                  }
                  // Collapse repeated consecutive labels (e.g. a series with two
                  // points per month) so the axis reads "Feb Mar Apr …" once
                  // each instead of "Feb Mar Mar Apr Apr …".
                  if (i > 0 && primary[i].label == primary[i - 1].label) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      primary[i].label,
                      style: TextStyle(color: t.grayLt, fontSize: 11),
                    ),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => t.navy,
              getTooltipItems: (spots) => [
                for (final s in spots)
                  LineTooltipItem(
                    fmt(s.y),
                    const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
          lineBarsData: [
            if (secondarySpots != null)
              LineChartBarData(
                spots: secondarySpots,
                isCurved: true,
                color: t.border2,
                barWidth: 2,
                dashArray: const [5, 5],
                dotData: const FlDotData(show: false),
              ),
            LineChartBarData(
              spots: primarySpots,
              isCurved: true,
              color: t.royal,
              barWidth: 3,
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    t.royal.withValues(alpha: 0.22),
                    t.royal.withValues(alpha: 0),
                  ],
                ),
              ),
              dotData: FlDotData(
                getDotPainter: (spot, percent, bar, index) {
                  final isLast = index == primarySpots.length - 1;
                  return FlDotCirclePainter(
                    radius: isLast ? 6 : 4,
                    color: isLast ? t.royal : t.surface,
                    strokeColor: t.royal,
                    strokeWidth: isLast ? 0 : 3,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One slice of an [AppDonutChart].
class DonutSegment {
  const DonutSegment(this.label, this.value, this.color);

  final String label;
  final double value;
  final Color color;
}

/// A conic donut with a centered value/caption label and an optional legend
/// list (the dashboard's "Fee Status" card shape).
class AppDonutChart extends StatelessWidget {
  const AppDonutChart({
    super.key,
    required this.segments,
    required this.centerValue,
    required this.centerCaption,
    this.showLegend = true,
    this.size = 132,
  });

  final List<DonutSegment> segments;
  final String centerValue;
  final String centerCaption;
  final bool showLegend;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final ringRadius = size / 2 - 16;

    final donut = SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: ringRadius - 16,
              sections: [
                for (final s in segments)
                  PieChartSectionData(
                    value: s.value <= 0 ? 0.0001 : s.value,
                    color: s.color,
                    radius: ringRadius,
                    showTitle: false,
                  ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                centerValue,
                style: TextStyle(
                  color: t.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                centerCaption,
                style: TextStyle(color: t.gray, fontSize: 10.5),
              ),
            ],
          ),
        ],
      ),
    );

    if (!showLegend) return donut;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        donut,
        const SizedBox(width: 22),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < segments.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                _LegendRow(segment: segments[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.segment});

  final DonutSegment segment;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: segment.color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            segment.label,
            style: TextStyle(color: t.text, fontSize: 12.5),
          ),
        ),
        Text(
          segment.value.round().toString(),
          style: TextStyle(
            color: t.text,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
            // Even digit widths so stacked legend counts line up (matches the
            // KPI/table number treatment).
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
