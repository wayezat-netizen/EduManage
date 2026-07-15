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
    this.feature,
    this.rail,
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

  /// A full-width "hero" card (e.g. the dark Transport strip) placed in the
  /// main column beneath the charts. Bold-layout only.
  final Widget? feature;

  /// Right-rail cards (calendar, today's schedule, …). When non-null the shell
  /// switches to the bold two-column dashboard layout from the design mockup;
  /// otherwise it keeps the classic single-column layout every other role uses.
  final List<Widget>? rail;

  /// Width of the right rail on wide screens (matches the mockup's 320px).
  static const double _railWidth = 320;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(context),
          if (banner != null) ...[
            const SizedBox(height: 20),
            banner!,
          ],
          const SizedBox(height: 24),
          if (rail != null)
            _boldBody(context)
          else
            _classicBody(context),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Row(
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
    );
  }

  // ---- Classic single-column layout (Teacher / Student / Finance) ----
  Widget _classicBody(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
        if (feature != null) ...[
          const SizedBox(height: 16),
          feature!,
        ],
        if (tableCard != null || feedCard != null) ...[
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, c) => _responsivePair(c, [?tableCard, ?feedCard]),
          ),
        ],
      ],
    );
  }

  // ---- Bold two-column layout with a right rail (Admin front page) ----
  Widget _boldBody(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        // Enough room for a comfortable main column plus the fixed rail.
        final twoCol = c.maxWidth >= 1040;
        final mainColumn = _mainColumn(twoCol ? null : c.maxWidth);
        final railColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rail!.length; i++) ...[
              if (i > 0) const SizedBox(height: 20),
              rail![i],
            ],
          ],
        );

        if (!twoCol) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [mainColumn, const SizedBox(height: 20), railColumn],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: mainColumn),
            const SizedBox(width: 20),
            SizedBox(width: _railWidth, child: railColumn),
          ],
        );
      },
    );
  }

  Widget _mainColumn(double? outerWidth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // KPI grid — always two columns on the main column (the mockup's 2×2),
        // collapsing to one only on a genuinely narrow phone.
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth >= 380 ? 2 : 1;
            // Shave a pixel so 2 cards + the 16px gap never overflow to a new
            // row on a sub-pixel rounding error.
            final itemW = (c.maxWidth - 16 * (cols - 1) - 1) / cols;
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [for (final kpi in kpis) SizedBox(width: itemW, child: kpi)],
            );
          },
        ),
        if (primaryChart != null || secondaryChart != null) ...[
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, c) => _responsivePair(c, [?primaryChart, ?secondaryChart]),
          ),
        ],
        if (feature != null) ...[
          const SizedBox(height: 16),
          feature!,
        ],
        if (tableCard != null) ...[
          const SizedBox(height: 16),
          tableCard!,
        ],
      ],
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
