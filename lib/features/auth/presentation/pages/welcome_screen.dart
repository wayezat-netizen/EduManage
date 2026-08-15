import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/school_identity.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../portal_palette.dart';

// Short names for the shared portal palette — the login screen reads the same
// values, so the welcome hand-off into it is seamless.
const Color _panelTop = PortalPalette.panelTop;
const Color _panelMid = PortalPalette.panelMid;
const Color _panelBottom = PortalPalette.panelBottom;
const Color _accent = PortalPalette.accent;
const Color _accentLight = PortalPalette.accentLight;
const Color _ink = PortalPalette.ink;
const Color _muted = PortalPalette.muted;
const Color _surface = PortalPalette.surface;
const Color _fieldBorder = PortalPalette.fieldBorder;

// ============================================================
// RESPONSIVE BREAKPOINTS
// ============================================================
// kBpXs  — very small phones (iPhone SE, small Androids)
// kBpSm  — regular phones / the "phone vs tablet" switch for the hero
// kBpMd  — the wide/narrow layout switch (tablets and up go "wide")
// kBpLg  — desktop widths where hero content starts getting a max-width cap
const double kBpXs = 380;
const double kBpSm = 600;
const double kBpMd = 900;
const double kBpLg = 1200;

/// EduManage — Welcome / Role-Selection Portal.
///
/// Mirrors the login screen's split: an immersive hero (over the campus photo)
/// on the left, and a full-height solid panel on the right that holds the role
/// selection. Below 900px it stacks into a single scroll. Below 600px
/// (regular phones) the hero/feature/stats content is dropped entirely —
/// there's no room for it — and the screen shows only the role-selection
/// card, centered over the background photo.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _navigating = false;

  void _goToLogin(BuildContext context, String role) {
    if (_navigating) return;
    setState(() {
      _navigating = true;
    });
    context.go('/login?role=$role');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _panelMid,
      body: LayoutBuilder(
        builder: (_, constraints) {
          final width = constraints.maxWidth;
          final isWide = width >= kBpMd;
          void onSelect(String r) => _goToLogin(context, r);

          if (isWide) {
            final tight = width < 1100;
            return Row(
              children: [
                // LEFT — hero over the campus photo (matches login flex 7).
                Expanded(
                  flex: 7,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const _HeroBackground(),
                      SafeArea(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            tight ? 32 : 48,
                            32,
                            tight ? 28 : 40,
                            32,
                          ),
                          child: _EntranceAnimation(
                            child: ConstrainedBox(
                              // Caps the hero column so text/cards don't
                              // stretch edge-to-edge on ultra-wide monitors.
                              constraints: BoxConstraints(
                                maxWidth: width >= kBpLg ? 760 : double.infinity,
                              ),
                              child: const _HeroContent(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // RIGHT — full-height solid panel (matches login flex 5).
                Expanded(
                  flex: 5,
                  child: _EntranceAnimation(
                    delayMs: 180,
                    child: _PortalPanel(onSelect: onSelect, tightPadding: tight),
                  ),
                ),
              ],
            );
          }

          // NARROW (< kBpMd) — single scroll over the photo.
          final isXs = width < kBpXs;
          final isSmallPhone = width < kBpSm;

          if (isSmallPhone) {
            // PHONES: no hero, no feature grid, no stats bar — just the
            // role-selection card, centered on the screen over the photo.
            // Keeps everything visible without scrolling on most devices,
            // and still scrolls gracefully on the very shortest screens.
            return Stack(
              fit: StackFit.expand,
              children: [
                const _HeroBackground(compact: true),
                SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.symmetric(
                        horizontal: isXs ? 14 : 20,
                        vertical: isXs ? 18 : 24,
                      ),
                      child: _EntranceAnimation(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: _PortalCardNarrow(
                            onSelect: onSelect,
                            rolesOnly: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          // TABLETS (kBpSm – kBpMd): keep the full hero + portal card, stacked.
          return Stack(
            fit: StackFit.expand,
            children: [
              const _HeroBackground(compact: true),
              SafeArea(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
                  child: _EntranceAnimation(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _HeroContent(compact: true),
                            const SizedBox(height: 28),
                            _PortalCardNarrow(onSelect: onSelect),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Campus photo → left-weighted violet scrim → corner vignette. The scrim now
/// uses the portal's violet so the photo reads as the same world as the login
/// screen it hands off to.
class _HeroBackground extends StatelessWidget {
  const _HeroBackground({this.compact = false});

  /// On narrow layouts the content sits over the WHOLE photo, so the scrim
  /// runs top-to-bottom and stays heavy — a left-weighted one would leave the
  /// text stranded on the bright side of the image.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Stack(
      fit: StackFit.expand,
      children: [
        // The source photo is ~2 MB and far larger than any viewport. Decoding
        // it at full size was the single biggest cost on this screen, and it
        // sits behind a heavy scrim anyway — so decode it at display scale.
        Image.asset(
          'assets/images/login_bg.jpg',
          fit: BoxFit.cover,
          alignment: const Alignment(0.3, 0.0),
          cacheWidth: 1600,
          filterQuality: FilterQuality.low,
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: compact
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      _panelTop.withValues(alpha: 0.88),
                      _panelMid.withValues(alpha: 0.93),
                      _panelBottom.withValues(alpha: 0.97),
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  )
                : LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      _panelBottom.withValues(alpha: 0.95),
                      _panelMid.withValues(alpha: 0.88),
                      _panelTop.withValues(alpha: 0.6),
                      _panelTop.withValues(alpha: 0.34),
                    ],
                    stops: const [0.0, 0.4, 0.75, 1.0],
                  ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(-0.5, -0.3),
              radius: 1.4,
              colors: [
                Colors.transparent,
                _panelBottom.withValues(alpha: 0.55),
              ],
              stops: const [0.5, 1.0],
            ),
          ),
        ),
      ],
      ),
    );
  }
}

/// Entrance animation for screen load. [delayMs] holds the child back so two
/// of these can be staggered — the hero lands first, the portal panel follows.
///
/// PERF: uses [FadeTransition]/[SlideTransition] rather than rebuilding an
/// `Opacity` + `Transform` every frame. Those two rebuild the wrapper on every
/// tick and keep a full-screen `saveLayer` alive for the whole run; the
/// transitions animate at the render-object level and drop the layer entirely
/// once opacity reaches 1. Duration is also short now — a long fade on first
/// paint is exactly what makes an app feel sluggish.
class _EntranceAnimation extends StatefulWidget {
  const _EntranceAnimation({required this.child, this.delayMs = 0});

  final Widget child;
  final int delayMs;

  static const int _runMs = 380;

  @override
  State<_EntranceAnimation> createState() => _EntranceAnimationState();
}

class _EntranceAnimationState extends State<_EntranceAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: _EntranceAnimation._runMs + widget.delayMs,
    ),
  );

  late final Animation<double> _in = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      widget.delayMs / (_EntranceAnimation._runMs + widget.delayMs),
      1,
      curve: Curves.easeOutCubic,
    ),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return FadeTransition(
      opacity: _in,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.03),
          end: Offset.zero,
        ).animate(_in),
        child: widget.child,
      ),
    );
  }
}

// ============================================================
// LEFT SIDE — BRAND IDENTITY, HEADLINE, FEATURE GRID, STATS
// ============================================================
class _HeroContent extends StatelessWidget {
  const _HeroContent({this.compact = false});

  final bool compact;

  // Accent variety for the feature tiles. Sky sits beside the brand blue
  // without fighting it; the warm pair and green carry the rest.
  static const Color _sky = Color(0xFF0EA5E9);
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _pink = Color(0xFFEF4444);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final width = MediaQuery.sizeOf(context).width;
    final isXs = compact && width < kBpXs;

    final features = <_FeatureData>[
      _FeatureData(
        Icons.shield_rounded,
        _accent,
        'Secure & Reliable',
        'Your data is always protected.',
      ),
      _FeatureData(
        Icons.bar_chart_rounded,
        _sky,
        'Live Analytics',
        'Real-time insights & reports.',
      ),
      _FeatureData(
        Icons.groups_rounded,
        t.green,
        'Students & Staff',
        'All connected on one platform.',
      ),
      _FeatureData(
        Icons.assignment_rounded,
        _orange,
        'Exams & Fees',
        'Everything at your fingertips.',
      ),
      _FeatureData(
        Icons.notifications_active_rounded,
        _pink,
        'Smart Notifications',
        'Instant alerts for fees, exams & more.',
      ),
      // NOTE: this used to be `t.gold`, which is #2563EB (blue) in the default
      // skin — the one cold tile on an otherwise violet page.
      _FeatureData(
        Icons.workspace_premium_rounded,
        _accentLight,
        'Trusted by Many',
        'Loved by 1,200+ students.',
      ),
    ];

    final header = _BrandHeader(compact: compact);
    final headline = _Headline(compact: compact);
    // Very narrow phones (<380px) can't hold two tiles side by side without
    // the text getting squeezed, so the grid drops to a single column there.
    final grid = _FeatureGrid(
      features: features,
      columns: compact ? (isXs ? 1 : 2) : 3,
    );
    final stats = const _StatsBar();

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          header,
          SizedBox(height: isXs ? 20 : 28),
          headline,
          SizedBox(height: isXs ? 18 : 24),
          grid,
          SizedBox(height: isXs ? 12 : 16),
          stats,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        const Spacer(),
        headline,
        const SizedBox(height: 26),
        grid,
        const Spacer(),
        stats,
      ],
    );
  }
}

/// Logo + school name + location + gold accent underline.
class _BrandHeader extends StatelessWidget {
  const _BrandHeader({required this.compact});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isXs = compact && width < kBpXs;

    final logoSize = isXs ? 50.0 : (compact ? 58.0 : 64.0);
    final nameFontSize = isXs ? 16.0 : (compact ? 18.0 : 20.0);
    final locationFontSize = isXs ? 12.0 : 13.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: logoSize,
              height: logoSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: _accent.withValues(alpha: 0.45),
                    blurRadius: 26,
                    spreadRadius: -5,
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/school_logo.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            SizedBox(width: isXs ? 12 : 16),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Future Foundation\nHigher Secondary School',
                    style: AppFont.display(
                      TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: nameFontSize,
                        height: 1.18,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_rounded,
                        size: 14,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Khairpur, Pakistan',
                        style: TextStyle(
                          fontSize: locationFontSize,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          width: 48,
          height: 4,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_accentLight, _accent]),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }
}

/// The two-line gradient headline + supporting sentence.
class _Headline extends StatelessWidget {
  const _Headline({required this.compact});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isXs = compact && width < kBpXs;

    final size = compact ? (isXs ? 26.0 : 34.0) : 46.0;
    final subtitleSize = isXs ? 14.0 : 16.0;

    // One display-face style for both lines, so the gradient line sits on the
    // exact same metrics as the solid one.
    final headline = AppFont.display(
      TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w800,
        fontSize: size,
        height: 1.05,
        letterSpacing: -1.6,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Smarter Management.', style: headline),
        ShaderMask(
          shaderCallback: (rect) => const LinearGradient(
            colors: [_accentLight, Colors.white],
          ).createShader(rect),
          child: Text('Stronger Education.', style: headline),
        ),
        SizedBox(height: isXs ? 12 : 16),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Text(
            'All the tools you need to run your school efficiently & effectively.',
            style: TextStyle(
              fontSize: subtitleSize,
              height: 1.55,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.78),
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// FEATURE GRID — clean, equal-cell rows (perfectly aligned)
// ============================================================
class _FeatureData {
  const _FeatureData(this.icon, this.color, this.title, this.subtitle);
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
}

class _FeatureGrid extends StatelessWidget {
  const _FeatureGrid({required this.features, required this.columns});
  final List<_FeatureData> features;
  final int columns;

  static const double _gap = 12;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < features.length; i += columns) {
      final cells = <Widget>[];
      for (var c = 0; c < columns; c++) {
        final index = i + c;
        if (c > 0) cells.add(const SizedBox(width: _gap));
        cells.add(
          Expanded(
            child: index < features.length
                ? _FeatureCard(data: features[index])
                : const SizedBox.shrink(),
          ),
        );
      }
      if (rows.isNotEmpty) rows.add(const SizedBox(height: _gap));
      rows.add(IntrinsicHeight(child: Row(children: cells)));
    }
    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }
}

/// Frosted feature tile — larger type, gentle hover lift, aligned to the grid.
class _FeatureCard extends StatefulWidget {
  const _FeatureCard({required this.data});
  final _FeatureData data;

  @override
  State<_FeatureCard> createState() => _FeatureCardState();
}

class _FeatureCardState extends State<_FeatureCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final accent = widget.data.color;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        transform: _hovered
            ? (Matrix4.identity()..translateByDouble(0.0, -3.0, 0.0, 1.0))
            : Matrix4.identity(),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: _hovered ? 0.13 : 0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _hovered
                ? accent.withValues(alpha: 0.55)
                : Colors.white.withValues(alpha: 0.12),
            width: _hovered ? 1.4 : 1.0,
          ),
          boxShadow: _hovered
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.20),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                    spreadRadius: -6,
                  ),
                ]
              : const [],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [accent, Color.lerp(accent, Colors.black, 0.22)!],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                    spreadRadius: -2,
                  ),
                ],
              ),
              child: Icon(widget.data.icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.data.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFont.display(
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.data.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 12.5,
                      height: 1.3,
                    ),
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

// ============================================================
// STATS BAR — translucent glass (synchronized with the feature cards)
// ============================================================
class _StatsBar extends StatelessWidget {
  const _StatsBar();

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    const items = [
      _StatItem(
        icon: Icons.account_balance_rounded,
        titlePrefix: 'Since ',
        targetValue: 2021,
        titleSuffix: '',
        subtitle: 'Building Better Futures',
      ),
      _StatItem(
        icon: Icons.groups_rounded,
        titlePrefix: '',
        targetValue: 1200,
        titleSuffix: '+ Students',
        subtitle: 'Growing Together',
      ),
      _StatItem(
        icon: Icons.workspace_premium_rounded,
        titlePrefix: '',
        targetValue: 100,
        titleSuffix: '% Commit',
        subtitle: 'To Excellence',
      ),
      _StatItem(
        icon: Icons.verified_user_rounded,
        isStatic: true,
        staticTitle: 'Safe & Secure',
        targetValue: 0,
        titleSuffix: '',
        subtitle: 'Data protection first',
      ),
    ];

    Widget content;
    if (width < kBpXs) {
      // Extra-small phones: four items stacked, each full width — the
      // safest layout, nothing gets squeezed.
      content = Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            items[i],
          ],
        ],
      );
    } else if (width < kBpSm) {
      // Small phones: a 2x2 grid so each tile keeps enough breathing room.
      content = Column(
        children: [
          Row(
            children: [
              Expanded(child: items[0]),
              const SizedBox(width: 12),
              Expanded(child: items[1]),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: items[2]),
              const SizedBox(width: 12),
              Expanded(child: items[3]),
            ],
          ),
        ],
      );
    } else {
      // Tablet and up: the original single row with dividers.
      content = Row(
        children: [
          Expanded(child: items[0]),
          const _StatDivider(),
          Expanded(child: items[1]),
          const _StatDivider(),
          Expanded(child: items[2]),
          const _StatDivider(),
          Expanded(child: items[3]),
        ],
      );
    }

    // NOTE: this used to be a BackdropFilter blur. Over a dark scrimmed photo
    // the blur was nearly invisible, but it forced a full-width saveLayer +
    // gaussian blur on every frame — including every frame of the entrance
    // animation above it. A flat translucent fill reads the same and costs
    // nothing.
    return RepaintBoundary(
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: width < kBpXs ? 16 : 22,
          vertical: width < kBpXs ? 14 : 16,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        ),
        child: content,
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.icon,
    this.titlePrefix = '',
    required this.targetValue,
    required this.titleSuffix,
    required this.subtitle,
    this.isStatic = false,
    this.staticTitle = '',
  });

  final IconData icon;
  final String titlePrefix;
  final int targetValue;
  final String titleSuffix;
  final String subtitle;
  final bool isStatic;
  final String staticTitle;

  @override
  Widget build(BuildContext context) {
    // Display face + tabular figures so the counters don't jitter as they run.
    final titleStyle = AppFont.display(
      const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 14.5,
        color: Colors.white,
        letterSpacing: -0.2,
        fontFeatures: [ui.FontFeature.tabularFigures()],
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: _accentLight.withValues(alpha: 0.20),
            shape: BoxShape.circle,
            border: Border.all(color: _accentLight.withValues(alpha: 0.34)),
          ),
          child: Icon(icon, color: _accentLight, size: 18),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Four stats share one row, so the headline shrinks rather than
              // overflowing when the bar gets tight.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: isStatic
                    ? Text(staticTitle, style: titleStyle)
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (titlePrefix.isNotEmpty)
                            Text(titlePrefix, style: titleStyle),
                          _AnimatedCountText(
                            target: targetValue,
                            textStyle: titleStyle,
                          ),
                          if (titleSuffix.isNotEmpty)
                            Text(titleSuffix, style: titleStyle),
                        ],
                      ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.62),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AnimatedCountText extends StatefulWidget {
  const _AnimatedCountText({required this.target, required this.textStyle});
  final int target;
  final TextStyle textStyle;

  @override
  State<_AnimatedCountText> createState() => _AnimatedCountTextState();
}

class _AnimatedCountTextState extends State<_AnimatedCountText>
    with SingleTickerProviderStateMixin {
  // Short on purpose: each tick re-lays out the number, four of these run at
  // once, and a counter that crawls for ~2s reads as the page being slow.
  late final AnimationController _controller = AnimationController(
    duration: const Duration(milliseconds: 750),
    vsync: this,
  );
  late final Animation<double> _animation = Tween<double>(
    begin: 0,
    end: widget.target.toDouble(),
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutExpo));

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, _) =>
          Text(_animation.value.toInt().toString(), style: widget.textStyle),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 30,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: Colors.white.withValues(alpha: 0.14),
    );
  }
}

// ============================================================
// RIGHT SIDE — FULL-HEIGHT ROLE-SELECTION PANEL
// ============================================================

/// The full-height solid panel used on wide layouts (mirrors the login
/// screen's right panel). Edge-to-edge surface, content centered vertically.
class _PortalPanel extends StatelessWidget {
  const _PortalPanel({required this.onSelect, this.tightPadding = false});
  final ValueChanged<String> onSelect;
  final bool tightPadding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _surface,
        boxShadow: [
          // Soft seam shadow so the panel reads as a lifted sheet over the photo.
          BoxShadow(
            color: _panelBottom.withValues(alpha: 0.4),
            blurRadius: 48,
            offset: const Offset(-10, 0),
            spreadRadius: -8,
          ),
        ],
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: tightPadding ? 32 : 48,
              vertical: 36,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: _PortalContent(onSelect: onSelect, large: true),
            ),
          ),
        ),
      ),
    );
  }
}

/// The rounded portal card used on narrow layouts.
class _PortalCardNarrow extends StatelessWidget {
  const _PortalCardNarrow({
    required this.onSelect,
    this.rolesOnly = false,
  });
  final ValueChanged<String> onSelect;
  final bool rolesOnly;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isXs = width < kBpXs;

    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _fieldBorder),
        boxShadow: [
          BoxShadow(
            color: _panelBottom.withValues(alpha: 0.34),
            blurRadius: 44,
            offset: const Offset(0, 24),
            spreadRadius: -16,
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          isXs ? 16 : 24,
          isXs ? 22 : 30,
          isXs ? 16 : 24,
          isXs ? 18 : 24,
        ),
        child: _PortalContent(
          onSelect: onSelect,
          large: false,
          rolesOnly: rolesOnly,
        ),
      ),
    );
  }
}

/// Shared portal content: logo, welcome, role tiles, security note, help tile.
class _PortalContent extends StatelessWidget {
  const _PortalContent({
    required this.onSelect,
    required this.large,
    this.rolesOnly = false,
  });
  final ValueChanged<String> onSelect;
  final bool large;
  final bool rolesOnly;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final width = MediaQuery.sizeOf(context).width;
    final isXs = !large && width < kBpXs;

    final logoSize = large ? 84.0 : (isXs ? 62.0 : 72.0);
    final titleSize = large ? 28.0 : (isXs ? 21.0 : 24.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!rolesOnly) Container(
          width: logoSize,
          height: logoSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(
              color: _accent.withValues(alpha: 0.14),
              width: 3,
            ),
            boxShadow: [
              BoxShadow(
                color: _accent.withValues(alpha: 0.22),
                blurRadius: 28,
                spreadRadius: -6,
              ),
            ],
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/images/school_logo.png',
              fit: BoxFit.cover,
            ),
          ),
        ),
        if (!rolesOnly) SizedBox(height: large ? 22 : (isXs ? 14 : 18)),
        if (!rolesOnly) RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: AppFont.display(
              TextStyle(
                fontSize: titleSize,
                fontWeight: FontWeight.w800,
                color: _ink,
                height: 1.15,
                letterSpacing: -0.8,
              ),
            ),
            children: const [
              TextSpan(text: 'Welcome to '),
              TextSpan(
                text: SchoolIdentity.shortName,
                style: TextStyle(color: _accent),
              ),
            ],
          ),
        ),
        if (!rolesOnly) const SizedBox(height: 8),
        if (!rolesOnly) const Text(
          'Please select your role to continue',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            color: _muted,
            fontWeight: FontWeight.w500,
            height: 1.45,
          ),
        ),
        SizedBox(height: rolesOnly ? 0 : (large ? 34 : (isXs ? 22 : 28))),
        // Each role keeps its own identity, now inside one violet family.
        _RoleTile(
          icon: Icons.admin_panel_settings_rounded,
          gradient: const [_panelMid, _accent],
          title: 'Administrator',
          subtitle: 'Full access to all modules, settings & management.',
          large: large,
          compactPadding: isXs,
          onTap: () => onSelect('admin'),
        ),
        SizedBox(height: isXs ? 10 : 14),
        _RoleTile(
          icon: Icons.co_present_rounded,
          gradient: const [_accent, _accentLight],
          title: 'Teacher',
          subtitle: 'Manage classes, attendance, marks & timetable.',
          large: large,
          compactPadding: isXs,
          onTap: () => onSelect('teacher'),
        ),
        SizedBox(height: isXs ? 10 : 14),
        _RoleTile(
          icon: Icons.school_rounded,
          gradient: [t.green, Color.lerp(t.green, _accent, 0.55)!],
          title: 'Student',
          subtitle: 'View your progress, attendance, fees & messages.',
          large: large,
          compactPadding: isXs,
          onTap: () => onSelect('student'),
        ),
        if (!rolesOnly) SizedBox(height: large ? 30 : (isXs ? 18 : 22)),
        if (!rolesOnly) Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline_rounded, size: 13, color: _muted),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'Each role requires its own authorized login',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: _muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        if (!rolesOnly) const SizedBox(height: 16),
        if (!rolesOnly) _HelpTile(t: t),
      ],
    );
  }
}

/// Role selection row — satisfying vertical lift, recessed→white surface,
/// accent glow, refined arrow. Scales up inside the wide panel.
class _RoleTile extends StatefulWidget {
  const _RoleTile({
    required this.icon,
    required this.gradient,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.large,
    this.compactPadding = false,
  });

  final IconData icon;
  final List<Color> gradient;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool large;
  final bool compactPadding;

  @override
  State<_RoleTile> createState() => _RoleTileState();
}

class _RoleTileState extends State<_RoleTile> {
  bool _hovered = false;
  bool _pressed = false;

  /// Hover lifts the tile; a press pushes it back down and in, so the tap is
  /// acknowledged before the screen transition takes over.
  Matrix4 get _transform {
    if (_pressed) {
      return Matrix4.identity()..scaleByDouble(0.975, 0.975, 1.0, 1.0);
    }
    if (_hovered) {
      return Matrix4.identity()..translateByDouble(0.0, -3.0, 0.0, 1.0);
    }
    return Matrix4.identity();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.gradient.first;
    final iconBox = widget.large ? 50.0 : (widget.compactPadding ? 40.0 : 44.0);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedContainer(
          duration: Duration(milliseconds: _pressed ? 90 : 200),
          curve: Curves.easeOutCubic,
          transform: _transform,
          transformAlignment: Alignment.center,
          padding: EdgeInsets.symmetric(
            horizontal: widget.compactPadding ? 12 : 16,
            vertical: widget.large ? 16 : (widget.compactPadding ? 11 : 13),
          ),
          decoration: BoxDecoration(
            // Resting tiles are white on the lavender panel; hover keeps them
            // white but lights the border and lifts them.
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _hovered ? accent : _fieldBorder,
              width: _hovered ? 1.5 : 1.0,
            ),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.18),
                      blurRadius: 22,
                      offset: const Offset(0, 12),
                      spreadRadius: -6,
                    ),
                  ]
                : const [],
          ),
          child: Row(
            children: [
              Container(
                width: iconBox,
                height: iconBox,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: widget.gradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: _hovered ? 0.4 : 0.26),
                      blurRadius: _hovered ? 14 : 10,
                      offset: const Offset(0, 4),
                      spreadRadius: -2,
                    ),
                  ],
                ),
                child: Icon(
                  widget.icon,
                  color: Colors.white,
                  size: widget.large ? 24 : (widget.compactPadding ? 18 : 21),
                ),
              ),
              SizedBox(width: widget.compactPadding ? 11 : 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title,
                      style: AppFont.display(
                        TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: widget.large
                              ? 17
                              : (widget.compactPadding ? 14.5 : 15.5),
                          color: _ink,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: widget.large
                            ? 12.5
                            : (widget.compactPadding ? 11 : 11.5),
                        color: _muted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: _hovered ? accent : _surface,
                  shape: BoxShape.circle,
                  boxShadow: _hovered
                      ? [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.35),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : const [],
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 15,
                  color: _hovered
                      ? Colors.white
                      : _muted.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HelpTile extends StatelessWidget {
  const _HelpTile({required this.t});
  final AppTokens t;

  /// Signed-out users have no in-app channel to reach anyone, so the useful
  /// answer here is the school's own contact details.
  Future<void> _showHelp(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      icon: const Icon(Icons.headset_mic_rounded, color: _accent, size: 28),
      title: const Text('Need help signing in?'),
      content: const Text(
        'Your school administrator issues and resets portal accounts.\n\n'
        'Reach the school office during working hours, or ask your class '
        'teacher to pass the request on, and they can restore your access '
        'from the admin portal.',
        style: TextStyle(height: 1.45),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Got it'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        // The tile advertises a chevron and a hover state, so it has to lead
        // somewhere — it used to be an empty handler.
        onTap: () => _showHelp(context),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: _accent.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _accent.withValues(alpha: 0.16)),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.headset_mic_rounded,
                  size: 17,
                  color: _accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Need help?',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: _accent,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Contact School Administrator',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: _accent.withValues(alpha: 0.82),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _accent, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
