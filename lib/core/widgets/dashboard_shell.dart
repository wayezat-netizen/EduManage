import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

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
  final Widget? search;
  final Widget? primaryChart;
  final Widget? secondaryChart;
  final Widget? tableCard;
  final Widget? feedCard;
  final Widget? banner;
  final List<Widget>? rail;

  static const double _railWidth = 320;
  static const double _maxContentWidth = 1680;
  static const double _chartHeight = 320;
  static const double _chartHeightNarrow = 240;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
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
          child: LayoutBuilder(
            builder: (context, outer) {
              final tight = outer.maxWidth < 480;
              final padding = tight
                  ? const EdgeInsets.fromLTRB(12, 14, 12, 14)
                  : const EdgeInsets.fromLTRB(24, 20, 24, 20);
              final showBanner = banner != null && !tight;
              return Padding(
                padding: padding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _header(context),
                    if (showBanner) ...[
                      const SizedBox(height: 14),
                      banner!,
                    ],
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
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return LayoutBuilder(
      builder: (context, c) {
        final narrow = c.maxWidth < 720;
        final showSearch = search != null && c.maxWidth >= 1100;
        final heading = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                        fontSize: narrow ? 20 : 27,
                        height: 1.1,
                        letterSpacing: -0.8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: t.green.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: t.green.withValues(alpha: 0.22)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(color: t.green, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 7),
                      Text('Live', style: TextStyle(color: t.green, fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.2)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              maxLines: narrow ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: t.gray, fontSize: 13.5),
            ),
          ],
        );

        final actionWidgets = actions == null
            ? null
            : Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: actions!,
              );

        if (narrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading,
              if (actionWidgets != null) ...[
                const SizedBox(height: 14),
                actionWidgets,
              ],
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: heading),
            if (showSearch) ...[
              const SizedBox(width: 24),
              SizedBox(width: 320, child: search!),
            ],
            if (actionWidgets != null) ...[
              const SizedBox(width: 16),
              actionWidgets,
            ],
          ],
        );
      },
    );
  }

  Widget _classicBody(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _kpiRow(),
        if (primaryChart != null || secondaryChart != null) ...[
          const SizedBox(height: 12),
          _chartsSection(),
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

  Widget _boldBodyFixed(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final twoCol = c.maxWidth >= 1050;

        if (twoCol) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _mainColumnFixed()),
              const SizedBox(width: 16),
              SizedBox(width: _railWidth, child: _railColumnFixed()),
            ],
          );
        }

        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _mainColumnScroll(),
              const SizedBox(height: 16),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _railWidth),
                  child: _railColumnScroll(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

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

  Widget _mainColumnScroll() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _kpiRow(),
        if (primaryChart != null || secondaryChart != null) ...[
          const SizedBox(height: 12),
          _chartsSection(),
        ],
        if (tableCard != null) ...[const SizedBox(height: 16), tableCard!],
      ],
    );
  }

  Widget _chartsSection() {
    return LayoutBuilder(
      builder: (context, c) {
        final children = <Widget>[?primaryChart, ?secondaryChart];
        if (children.isEmpty) return const SizedBox.shrink();
        final wide = c.maxWidth >= 760;

        if (children.length == 1) {
          return SizedBox(height: wide ? _chartHeight : _chartHeightNarrow, child: children.first);
        }

        if (wide) {
          return SizedBox(
            height: _chartHeight,
            child: Row(
              children: [
                Expanded(flex: 3, child: children[0]),
                const SizedBox(width: 12),
                Expanded(flex: 2, child: children[1]),
              ],
            ),
          );
        }

        return Column(
          children: [
            SizedBox(height: _chartHeightNarrow, child: children[0]),
            const SizedBox(height: 12),
            SizedBox(height: _chartHeightNarrow, child: children[1]),
          ],
        );
      },
    );
  }

  Widget _kpiRow() {
    return LayoutBuilder(
      builder: (context, c) {
        final narrow = c.maxWidth < 640;
        if (!narrow) {
          return Row(
            children: [
              for (var i = 0; i < kpis.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: SizedBox(height: 174, child: kpis[i])),
              ],
            ],
          );
        }
        const gap = 10.0;
        final tileWidth = (c.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final kpi in kpis)
              SizedBox(width: tileWidth, height: 164, child: kpi),
          ],
        );
      },
    );
  }

  static Widget _responsivePair(BoxConstraints constraints, List<Widget> children) {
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
