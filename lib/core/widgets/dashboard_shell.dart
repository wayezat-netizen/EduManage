import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// The shared role-dashboard layout: a greeting header with optional actions,
/// a responsive KPI row, an optional chart pair, an optional table/feed pair,
/// and an optional banner. Every role dashboard (Admin, Finance, Teacher,
/// Student) composes this instead of hand-copying the same `Wrap`/`Row`
/// responsive scaffolding per screen.
class DashboardShell extends StatelessWidget {
  const DashboardShell({
    super.key,
    required this.greeting,
    required this.subtitle,
    required this.kpis,
    this.actions,
    this.primaryChart,
    this.secondaryChart,
    this.tableCard,
    this.feedCard,
    this.banner,
  });

  final String greeting;
  final String subtitle;
  final List<Widget> kpis;
  final List<Widget>? actions;
  final Widget? primaryChart;
  final Widget? secondaryChart;
  final Widget? tableCard;
  final Widget? feedCard;
  final Widget? banner;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greeting,
                      style: TextStyle(color: t.text, fontSize: 24, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: TextStyle(color: t.gray)),
                  ],
                ),
              ),
              if (actions != null) ...[
                const SizedBox(width: 16),
                Wrap(spacing: 10, runSpacing: 10, children: actions!),
              ],
            ],
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [for (final kpi in kpis) SizedBox(width: 240, child: kpi)],
          ),
          if (primaryChart != null || secondaryChart != null) ...[
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, c) => _responsivePair(c, [?primaryChart, ?secondaryChart]),
            ),
          ],
          if (tableCard != null || feedCard != null) ...[
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, c) => _responsivePair(c, [?tableCard, ?feedCard]),
            ),
          ],
          if (banner != null) ...[
            const SizedBox(height: 16),
            banner!,
          ],
        ],
      ),
    );
  }

  /// Lays 1-2 cards side by side (3:2 split) on wide screens, stacked below
  /// 760px. A single card just fills the available width.
  static Widget _responsivePair(BoxConstraints constraints, List<Widget> children) {
    if (children.isEmpty) return const SizedBox.shrink();
    if (children.length == 1) return children.first;
    final wide = constraints.maxWidth >= 760;
    if (!wide) {
      return Column(children: [children[0], const SizedBox(height: 16), children[1]]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 3, child: children[0]),
        const SizedBox(width: 16),
        Expanded(flex: 2, child: children[1]),
      ],
    );
  }
}
