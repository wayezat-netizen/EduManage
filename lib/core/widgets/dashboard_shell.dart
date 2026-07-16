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

  /// Fixed chart-pair height. Charts need *some* bounded height to render
  /// (the line chart inside is Expanded internally), and giving them a fixed
  /// number here — instead of an Expanded that eats "whatever's left" — is
  /// what lets the rest of the page use natural sizes and scroll safely.
  static const double _chartHeight = 320;

  @override
  Widget build(BuildContext context) {
    // The body (KPIs + charts + feature + table, or the bold rail layout) no
    // longer tries to force-fit itself into the remaining screen height via
    // Expanded everywhere. Instead every section below uses its own natural
    // or fixed height, and the whole thing scrolls if it doesn't fit —
    // this is what avoids both the old overflow AND the old
    // "BoxConstraints forces an infinite height" / IntrinsicHeight crash
    // (that crash came from wrapping Expanded-heavy content in
    // IntrinsicHeight, which can't compute intrinsic size for flex children —
    // we don't do that anymore).
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(context),
          if (banner != null) ...[
            const SizedBox(height: 12),
            banner!,
          ],
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: rail != null ? _boldBody(context) : _classicBody(context),
            ),
          ),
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
                style: TextStyle(color: t.text, fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(color: t.gray, fontSize: 13)),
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
        _kpiRow(),
        if (primaryChart != null || secondaryChart != null) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: _chartHeight,
            child: LayoutBuilder(
              builder: (context, c) => _responsivePair(c, [?primaryChart, ?secondaryChart]),
            ),
          ),
        ],
        if (feature != null) ...[
          const SizedBox(height: 12),
          feature!,
        ],
        if (tableCard != null || feedCard != null) ...[
          const SizedBox(height: 12),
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
        // Only used to decide side-by-side vs stacked — no longer used to
        // force a matching height between the two columns.
        final twoCol = c.maxWidth >= 1040;
        final mainColumn = _mainColumn();
        final railColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rail!.length; i++) ...[
              if (i > 0) const SizedBox(height: 14),
              rail![i],
            ],
          ],
        );

        if (!twoCol) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              mainColumn,
              const SizedBox(height: 14),
              railColumn,
            ],
          );
        }
        // No CrossAxisAlignment.stretch here on purpose: stretch would force
        // Row to need a bounded height to match both columns — exactly the
        // thing that breaks once this whole body sits inside a
        // SingleChildScrollView. Expanded below is only doing WIDTH (main
        // axis) work, which is always safe regardless of height.
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: mainColumn),
            const SizedBox(width: 16),
            SizedBox(width: _railWidth, child: railColumn),
          ],
        );
      },
    );
  }

  Widget _mainColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _kpiRow(),
        if (primaryChart != null || secondaryChart != null) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: _chartHeight,
            child: LayoutBuilder(
              builder: (context, c) => _responsivePair(c, [?primaryChart, ?secondaryChart]),
            ),
          ),
        ],
        if (feature != null) ...[
          const SizedBox(height: 12),
          feature!,
        ],
        if (tableCard != null) ...[
          const SizedBox(height: 12),
          tableCard!,
        ],
      ],
    );
  }

  /// Always exactly one row, one card per column — never wraps to a second
  /// row, so this never causes a scroll no matter how many KPIs you pass in
  /// (design assumes 4).
  Widget _kpiRow() {
    return Row(
      children: [
        for (var i = 0; i < kpis.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(child: kpis[i]),
        ],
      ],
    );
  }

  /// Lays 1-2 cards side by side (3:2 split) on wide screens, stacked below
  /// 760px. A single card just fills the available width.
  ///
  /// No CrossAxisAlignment.stretch anywhere here: that's what used to force
  /// this Row/Column to require a bounded height from its parent. Without
  /// it, each card just takes its own natural height and the Row/Column
  /// sizes itself to the tallest one — works whether the parent gives a
  /// fixed height (chart pair, via the SizedBox above) or an unbounded one
  /// (inside the outer SingleChildScrollView).
  static Widget _responsivePair(BoxConstraints constraints, List<Widget> children) {
    if (children.isEmpty) return const SizedBox.shrink();
    if (children.length == 1) return children.first;
    final wide = constraints.maxWidth >= 760;
    if (!wide) {
      return Column(
        children: [
          children[0],
          const SizedBox(height: 12),
          children[1],
        ],
      );
    }
    return Row(
      children: [
        Expanded(flex: 3, child: children[0]),
        const SizedBox(width: 12),
        Expanded(flex: 2, child: children[1]),
      ],
    );
  }
}