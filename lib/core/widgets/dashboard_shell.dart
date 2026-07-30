import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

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
    this.search,
    this.primaryChart,
    this.secondaryChart,
    this.tableCard,
    this.feedCard,
    this.banner,
    this.rail,
  });

  final String greeting;
  final String subtitle;
  final List<Widget> kpis;
  final List<Widget>? actions;

  /// Optional search field rendered in the header, between the greeting and the
  /// actions (collapses out of the way on narrow screens).
  final Widget? search;
  final Widget? primaryChart;
  final Widget? secondaryChart;
  final Widget? tableCard;
  final Widget? feedCard;
  final Widget? banner;

  /// Right-rail cards (calendar, today's schedule, …). When non-null the shell
  /// switches to the bold two-column dashboard layout from the design mockup;
  /// otherwise it keeps the classic single-column layout every other role uses.
  final List<Widget>? rail;

  /// Width of the right rail on wide screens (matches the mockup's 320px).
  static const double _railWidth = 320;

  /// Widest the dashboard content column ever gets; beyond this it centers
  /// inside the available space instead of stretching.
  static const double _maxContentWidth = 1680;

  /// Minimum body height the bold layout needs to lay everything out on one
  /// screen without scrolling. The admin front page was restructured to three
  /// main-column rows (KPIs · charts · Transport+Admissions side by side) with
  /// height-adaptive charts and a rail whose agenda fills the remaining space,
  /// so it now lays out cleanly in ~557px of body height (measured) — down from
  /// ~690px. That lets the fixed, non-scrolling one-screen layout engage on
  /// essentially any real laptop/desktop window at 100% zoom, even with the
  /// overdue-fees banner showing. Below this — an unusually short window or
  /// heavy OS display scaling — we still fall back to a graceful scroll.
  static const double _boldFixedMinHeight = 610;

  /// Fixed chart-pair height. Charts need *some* bounded height to render
  /// (the line chart inside is Expanded internally), and giving them a fixed
  /// number here — instead of an Expanded that eats "whatever's left" — is
  /// what lets the rest of the page use natural sizes and scroll safely.
  static const double _chartHeight = 320;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      // Light slate-blue backdrop behind cards, warmed by a soft brand glow in
      // the top-left corner so the page has a light source instead of reading
      // as one flat grey field.
      decoration: BoxDecoration(
        color: t.bg2,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(t.royal.withValues(alpha: 0.05), t.bg2),
            t.bg2,
          ],
          stops: const [0.0, 0.55],
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(context),
                if (banner != null) ...[const SizedBox(height: 14), banner!],
                const SizedBox(height: 20),
                Expanded(
                  child: rail != null
                      ? _boldBodyFixed(context)
                      : SingleChildScrollView(
                          physics: const ClampingScrollPhysics(),
                          child: _classicBody(context),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return LayoutBuilder(
      builder: (context, c) {
        // The search field only earns its place once the header is wide enough
        // for the greeting + actions to keep breathing room around it.
        final showSearch = search != null && c.maxWidth >= 1100;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The greeting is the page's headline, not a chip. A small
                  // "live" dot beside it carries the signal the old pill did.
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          greeting,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFont.display(
                            TextStyle(
                              color: t.text,
                              fontSize: 27,
                              height: 1.1,
                              letterSpacing: -0.8,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: t.green.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: t.green.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: t.green,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              'Live',
                              style: TextStyle(
                                color: t.green,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: t.gray, fontSize: 13.5),
                  ),
                ],
              ),
            ),
            if (showSearch) ...[
              const SizedBox(width: 24),
              SizedBox(width: 320, child: search!),
            ],
            if (actions != null) ...[
              const SizedBox(width: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: actions!,
              ),
            ],
          ],
        );
      },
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
              builder: (context, c) =>
                  _responsivePair(c, [?primaryChart, ?secondaryChart]),
            ),
          ),
        ],
        if (tableCard != null || feedCard != null) ...[
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, c) =>
                _responsivePair(c, [?tableCard, ?feedCard]),
          ),
        ],
      ],
    );
  }

  // ---- Bold two-column layout with a right rail (Admin front page) ----
  //
  // Non-scrolling: the Row is stretched to the full available height, both
  // columns fill it, and their flexible members (the chart pair on the left,
  // the last rail card on the right) expand/compress so nothing overflows and
  // the page never scrolls at 100% zoom. Below a narrow breakpoint we can't
  // honour "one screen, side by side", so we fall back to a stacked scroll.
  Widget _boldBodyFixed(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final twoCol = c.maxWidth >= 1040;
        final tallEnough = c.maxHeight >= _boldFixedMinHeight;

        // Fixed, non-scrolling one-screen layout — the requested behaviour when
        // there's a normal desktop's worth of height. Row stretch gives both
        // columns the full height; each distributes it internally with Expanded.
        if (twoCol && tallEnough) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _mainColumnFixed()),
              const SizedBox(width: 16),
              SizedBox(width: _railWidth, child: _railColumnFixed()),
            ],
          );
        }

        // Fallback for windows too short (or too narrow) to fit everything at
        // once: scroll with natural heights rather than clipping content.
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: twoCol
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _mainColumnScroll()),
                    const SizedBox(width: 16),
                    SizedBox(width: _railWidth, child: _railColumnScroll()),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _mainColumnScroll(),
                    const SizedBox(height: 16),
                    _railColumnScroll(),
                  ],
                ),
        );
      },
    );
  }

  /// Right rail with natural card heights for the scrolling fallback (no
  /// Expanded, since the parent height is unbounded here).
  Widget _railColumnScroll() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rail!.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          rail![i],
        ],
      ],
    );
  }

  /// Left column for the non-scrolling bold layout: fixed KPI row on top, the
  /// chart pair as the single flexible member (it absorbs slack and compresses
  /// so the column always fits), then the table card. Keeping the main column
  /// to three rows (KPIs · charts · table) is what lets the whole dashboard fit
  /// one screen without scrolling.
  Widget _mainColumnFixed() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _kpiRow(),
        if (primaryChart != null || secondaryChart != null) ...[
          const SizedBox(height: 16),
          Expanded(child: _boldChartPair()),
        ],
        if (tableCard != null) ...[const SizedBox(height: 16), tableCard!],
      ],
    );
  }

  /// Right rail for the non-scrolling bold layout: every card but the last
  /// keeps its natural height, and the LAST one absorbs the remaining space —
  /// so the agenda fills the rail to the bottom instead of leaving a dead band
  /// under it. Cards that get a bounded height (e.g. [ScheduleCard]) spread
  /// their rows to suit.
  Widget _railColumnFixed() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rail!.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          if (i == rail!.length - 1) Expanded(child: rail![i]) else rail![i],
        ],
      ],
    );
  }

  /// Chart pair sized to fill the height it's given (unlike [_responsivePair],
  /// which stays stretch-free for the unbounded classic/table cases). Cards are
  /// stretched so their internal `Expanded` chart areas fill the row.
  Widget _boldChartPair() {
    final children = <Widget>[?primaryChart, ?secondaryChart];
    if (children.isEmpty) return const SizedBox.shrink();
    if (children.length == 1) return children.first;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: 3, child: children[0]),
        const SizedBox(width: 12),
        Expanded(flex: 2, child: children[1]),
      ],
    );
  }

  /// Left column used only in the narrow stacked fallback (still scrolls). Uses
  /// the fixed chart height so it lays out with an unbounded parent height.
  Widget _mainColumnScroll() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _kpiRow(),
        if (primaryChart != null || secondaryChart != null) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: _chartHeight,
            child: LayoutBuilder(
              builder: (context, c) => c.maxWidth >= 760
                  // Bounded height here, so stretch both cards to equal height
                  // (the wider chart + the donut card fill the row together)
                  // instead of letting the short donut card float with dead
                  // space beside the tall chart.
                  ? _boldChartPair()
                  : _responsivePair(c, [?primaryChart, ?secondaryChart]),
            ),
          ),
        ],
        if (tableCard != null) ...[const SizedBox(height: 16), tableCard!],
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
  static Widget _responsivePair(
    BoxConstraints constraints,
    List<Widget> children,
  ) {
    if (children.isEmpty) return const SizedBox.shrink();
    if (children.length == 1) return children.first;
    final wide = constraints.maxWidth >= 760;
    if (!wide) {
      return Column(
        children: [children[0], const SizedBox(height: 12), children[1]],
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
