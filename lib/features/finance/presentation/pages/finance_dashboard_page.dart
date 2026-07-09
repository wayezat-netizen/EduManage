/// Finance dashboard — the four headline KPIs (Expected · Collected · Pending ·
/// Defaulters) plus a collection-rate bar. Reads [FinanceSummary] via the
/// controller; renders loading / error / data states (screen DoD).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/finance_summary.dart';
import '../controllers/finance_dashboard_controller.dart';
import '../finance_format.dart';

class FinanceDashboardPage extends ConsumerWidget {
  const FinanceDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final summary = ref.watch(financeDashboardControllerProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Finance Overview',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: t.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Fee collection at a glance for the current term.',
            style: TextStyle(color: t.gray),
          ),
          const SizedBox(height: 24),
          summary.when(
            loading: () => const Padding(
              padding: EdgeInsets.only(top: 64),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load finance data',
              message: error is Failure ? error.message : error.toString(),
              action: FilledButton(
                onPressed: () =>
                    ref.invalidate(financeDashboardControllerProvider),
                child: const Text('Retry'),
              ),
            ),
            data: (s) => _SummaryView(summary: s),
          ),
        ],
      ),
    );
  }
}

class _SummaryView extends StatelessWidget {
  const _SummaryView({required this.summary});

  final FinanceSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Expected',
                value: formatPkr(summary.expected),
                icon: Icons.request_quote_rounded,
                tint: t.royal,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Collected',
                value: formatPkr(summary.collected),
                icon: Icons.check_circle_rounded,
                tint: t.green,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Pending',
                value: formatPkr(summary.pending),
                icon: Icons.hourglass_bottom_rounded,
                tint: t.amber,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Defaulters',
                value: summary.defaulters.toString(),
                icon: Icons.report_problem_rounded,
                tint: t.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _CollectionRateCard(rate: summary.collectionRate),
      ],
    );
  }
}

class _CollectionRateCard extends StatelessWidget {
  const _CollectionRateCard({required this.rate});

  final double rate;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final pct = (rate * 100).clamp(0, 100);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Collection Rate',
                style: TextStyle(
                  color: t.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${pct.toStringAsFixed(0)}%',
                style: TextStyle(
                  color: t.royal,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: rate.clamp(0, 1).toDouble(),
              minHeight: 10,
              backgroundColor: t.bg2,
              valueColor: AlwaysStoppedAnimation(t.green),
            ),
          ),
        ],
      ),
    );
  }
}
