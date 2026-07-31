/// Finance dashboard — the four headline KPIs (Expected · Collected · Pending ·
/// Defaulters) plus a collection-rate bar. Reads [FinanceSummary] via the
/// controller; renders loading / error / data states (screen DoD).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/finance_summary.dart';
import '../controllers/finance_dashboard_controller.dart';
import '../../../../core/utils/money_format.dart';

class FinanceDashboardPage extends ConsumerWidget {
  const FinanceDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(financeDashboardControllerProvider);

    return summary.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Padding(
        padding: const EdgeInsets.all(24),
        child: EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load finance data',
          message: error is Failure ? error.message : error.toString(),
          action: FilledButton(
            onPressed: () => ref.invalidate(financeDashboardControllerProvider),
            child: const Text('Retry'),
          ),
        ),
      ),
      data: (s) => _SummaryView(summary: s),
    );
  }
}

class _SummaryView extends StatelessWidget {
  const _SummaryView({required this.summary});

  final FinanceSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return DashboardShell(
      greeting: 'Finance Overview',
      subtitle: 'Fee collection at a glance for the current term.',
      // The KPI row is the hero of this screen, so it uses the same bold
      // gradient surface as the admin front page. Tints stay semantic — brand
      // blue for what is billed, green for money in, amber for money still
      // out, red for money that is late.
      kpis: [
        StatCard(
          bold: true,
          label: 'Expected',
          value: formatPkr(summary.expected),
          icon: Icons.request_quote_rounded,
          tint: t.royal,
          caption: 'billed this term',
        ),
        StatCard(
          bold: true,
          label: 'Collected',
          value: formatPkr(summary.collected),
          icon: Icons.check_circle_rounded,
          tint: t.green,
          caption: summary.partiallyPaid == 1
              ? 'incl. 1 part payment'
              : 'incl. ${summary.partiallyPaid} part payments',
        ),
        StatCard(
          bold: true,
          label: 'Pending',
          value: formatPkr(summary.pending),
          icon: Icons.hourglass_bottom_rounded,
          tint: t.amber,
          // Arrears are the part of Pending that has already rolled over from
          // an earlier month — the number that tells you collection is
          // slipping rather than merely young.
          caption: summary.arrears > 0
              ? 'incl. ${formatPkr(summary.arrears)} arrears'
              : 'nothing carried forward',
        ),
        StatCard(
          bold: true,
          label: 'Overdue',
          value: formatPkr(summary.overdue),
          icon: Icons.report_problem_rounded,
          tint: t.red,
          caption: summary.defaulters == 1
              ? '1 defaulter'
              : '${summary.defaulters} defaulters',
        ),
      ],
      primaryChart: _CollectionRateCard(summary: summary),
    );
  }
}

/// The collection-rate hero: the rate as a large tinted figure, one stacked
/// bar splitting the term's billing into settled / still due / late, the same
/// three amounts spelled out, and — where there is room — the identical split
/// as the donut the admin dashboard uses for fee status.
///
/// Every figure comes off the [FinanceSummary] this card is handed; nothing is
/// derived a second way.
class _CollectionRateCard extends StatelessWidget {
  const _CollectionRateCard({required this.summary});

  final FinanceSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final rate = summary.collectionRate.clamp(0.0, 1.0);
    // Overdue is a subset of pending, so the middle band is what is still owed
    // but not yet late — otherwise the segments double-count the same rupees.
    final dueSoon = math.max(0.0, summary.pending - summary.overdue);
    final tone = rate >= 0.75 ? t.green : (rate >= 0.4 ? t.amber : t.red);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: LayoutBuilder(
        builder: (context, c) {
          // The donut only earns its place once the summary column beside it
          // still has room to breathe.
          final showDonut = c.maxWidth >= 620;

          final body = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Collection Rate',
                          style: TextStyle(
                            color: t.text,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${formatPkr(summary.collected)} collected of '
                          '${formatPkr(summary.expected)} expected',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: t.gray, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // The headline figure, tinted by how healthy the rate is.
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: rate * 100),
                    duration: const Duration(milliseconds: 620),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => Text(
                      '${v.toStringAsFixed(0)}%',
                      style: AppFont.display(
                        TextStyle(
                          color: tone,
                          fontSize: 32,
                          height: 1,
                          letterSpacing: -1,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _StackedBar(
                segments: [
                  (summary.collected, t.green),
                  (dueSoon, t.amber),
                  (summary.overdue, t.red),
                ],
                track: t.bg2,
              ),
              const SizedBox(height: 16),
              // Wraps rather than clipping when the card gets narrow.
              Wrap(
                spacing: 22,
                runSpacing: 12,
                children: [
                  _MixLegend(
                    color: t.green,
                    label: 'Collected',
                    value: formatPkr(summary.collected),
                  ),
                  _MixLegend(
                    color: t.amber,
                    label: 'Still due',
                    value: formatPkr(dueSoon),
                  ),
                  _MixLegend(
                    color: t.red,
                    label: 'Overdue',
                    value: formatPkr(summary.overdue),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: t.bg2,
                  borderRadius: BorderRadius.circular(t.radius),
                  border: Border.all(color: t.border),
                ),
                child: Row(
                  children: [
                    Icon(Icons.insights_rounded, size: 16, color: t.gray),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        summary.arrears > 0
                            ? '${formatPkr(summary.arrears)} of what is still '
                                  'due was carried forward from an earlier '
                                  'month.'
                            : 'Nothing has been carried forward from an '
                                  'earlier month.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: t.gray,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          if (!showDonut) return body;

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: body),
              const SizedBox(width: 26),
              AppDonutChart(
                size: 158,
                showLegend: false,
                centerValue: '${(rate * 100).toStringAsFixed(0)}%',
                centerCaption: 'collected',
                segments: [
                  DonutSegment('Collected', summary.collected, t.green),
                  DonutSegment('Still due', dueSoon, t.amber),
                  DonutSegment('Overdue', summary.overdue, t.red),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A colour swatch, what it means, and how much of it there is.
class _MixLegend extends StatelessWidget {
  const _MixLegend({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 9),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: t.gray,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                color: t.text,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.1,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// One rounded track carrying several proportional bands, revealed left to
/// right on first paint. Zero-value bands are skipped so a hairline of colour
/// never implies money that isn't there.
class _StackedBar extends StatelessWidget {
  const _StackedBar({required this.segments, required this.track});

  final List<(double, Color)> segments;
  final Color track;

  @override
  Widget build(BuildContext context) {
    final total = segments.fold<double>(0, (sum, s) => sum + math.max(0, s.$1));
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 10,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: track)),
            if (total > 0)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 620),
                curve: Curves.easeOutCubic,
                builder: (context, grow, child) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: grow,
                  child: child,
                ),
                child: Row(
                  children: [
                    for (final (value, color) in segments)
                      if (value > 0)
                        Expanded(
                          flex: (value / total * 10000).round().clamp(1, 10000),
                          child: ColoredBox(color: color),
                        ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
