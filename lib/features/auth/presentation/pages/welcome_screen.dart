import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_tokens.dart';

/// EduManage — Welcome / Role-Selection Portal.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _goToLogin(BuildContext context, String role) {
    context.go('/login?role=$role');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Scaffold(
      backgroundColor: t.navy,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Shared background photo
          Image.asset(
            'assets/images/login_bg.jpg',
            fit: BoxFit.cover,
            alignment: const Alignment(0.3, 0.0),
          ),
          // 2. Prototype Scrim Overlay
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    t.navy.withValues(alpha: 0.95),
                    t.navy.withValues(alpha: 0.85),
                    t.navy.withValues(alpha: 0.40),
                    t.navy.withValues(alpha: 0.15),
                  ],
                  stops: const [0.0, 0.35, 0.70, 1.0],
                ),
              ),
            ),
          ),
          // 3. Responsive main content body
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
              child: _EntranceAnimation(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Left Column: Hero branding, features, stats
                    const Expanded(flex: 58, child: _HeroContent()),
                    const SizedBox(width: 36),
                    // Right Column: Elongated, overflow-safe Portal selection Card
                    SizedBox(
                      width: 420,
                      child: Center(
                        child: _PortalCard(
                          onSelect: (r) => _goToLogin(context, r),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Entrance animation for screen load.
class _EntranceAnimation extends StatelessWidget {
  const _EntranceAnimation({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, (1 - v) * 24),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

// ============================================================
// LEFT SIDE — BRAND IDENTITY & SYMMETRICAL FEATURE TILES
// ============================================================
class _HeroContent extends StatelessWidget {
  const _HeroContent();

  static const Color _purple = Color(0xFF8B5CF6);
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _pink = Color(0xFFEF4444);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Section: School branding
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24, width: 2),
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/school_logo.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Future Foundation\nHigher Secondary School',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_rounded,
                      size: 14,
                      color: Colors.white.withValues(alpha: 0.75),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Khairpur, Pakistan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: 44,
          height: 4,
          decoration: BoxDecoration(
            color: t.gold,
            borderRadius: BorderRadius.circular(2),
          ),
        ),

        const Spacer(),

        // Middle Section: Dynamic headings and feature layout grid
        Text(
          'Smarter Management.',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 42,
            height: 1.1,
            letterSpacing: -1.0,
          ),
        ),
        ShaderMask(
          shaderCallback: (rect) => LinearGradient(
            colors: [t.royalLight, Colors.white],
          ).createShader(rect),
          child: Text(
            'Stronger Education.',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 42,
              height: 1.1,
              letterSpacing: -1.0,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'All the tools you need to run your school efficiently & effectively.',
          style: TextStyle(
            fontSize: 15,
            height: 1.4,
            fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.85),
          ),
        ),
        const SizedBox(height: 20),

        // Feature Card Grid
        Row(
          children: [
            Expanded(
              child: _InteractiveFeatureCard(
                icon: Icons.shield_rounded,
                iconColor: t.royal,
                title: 'Secure & Reliable',
                subtitle: 'Your data is always protected.',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _InteractiveFeatureCard(
                icon: Icons.bar_chart_rounded,
                iconColor: _purple,
                title: 'Live Analytics',
                subtitle: 'Real-time insights & reports.',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _InteractiveFeatureCard(
                icon: Icons.groups_rounded,
                iconColor: t.green,
                title: 'Students & Staff',
                subtitle: 'All connected on one platform.',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _InteractiveFeatureCard(
                icon: Icons.assignment_rounded,
                iconColor: _orange,
                title: 'Exams & Fees',
                subtitle: 'Everything at your fingertips.',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        Row(
          children: [
            Expanded(
              child: _InteractiveFeatureCard(
                icon: Icons.notifications_active_rounded,
                iconColor: _pink,
                title: 'Smart Notifications',
                subtitle: 'Instant alerts for attendance, fees, exams & more.',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _InteractiveFeatureCard(
                icon: Icons.star_rounded,
                iconColor: t.gold,
                title: 'Trusted by Many',
                subtitle: 'Loved by 1,200+ active student registrations.',
              ),
            ),
          ],
        ),

        const Spacer(),

        // Bottom Section: Stats bar
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 25,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: _StatItem(
                  icon: Icons.account_balance_rounded,
                  titlePrefix: 'Since ',
                  targetValue: 2021,
                  titleSuffix: '',
                  subtitle: 'Building Better Futures',
                ),
              ),
              _StatDivider(),
              const Expanded(
                child: _StatItem(
                  icon: Icons.groups_rounded,
                  titlePrefix: '',
                  targetValue: 1200,
                  titleSuffix: '+ Students',
                  subtitle: 'Growing Together',
                ),
              ),
              _StatDivider(),
              const Expanded(
                child: _StatItem(
                  icon: Icons.workspace_premium_rounded,
                  titlePrefix: '',
                  targetValue: 100,
                  titleSuffix: '% Commit',
                  subtitle: 'To Excellence',
                ),
              ),
              _StatDivider(),
              const Expanded(
                child: _StatItem(
                  icon: Icons.verified_user_rounded,
                  isStatic: true,
                  staticTitle: 'Safe & Secure',
                  targetValue: 0,
                  titleSuffix: '',
                  subtitle: 'Data protection first',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Standardized interactive feature tile.
class _InteractiveFeatureCard extends StatefulWidget {
  const _InteractiveFeatureCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  @override
  State<_InteractiveFeatureCard> createState() =>
      _InteractiveFeatureCardState();
}

class _InteractiveFeatureCardState extends State<_InteractiveFeatureCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutQuad,
        height: 96,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _isHovered
              ? Colors.white.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _isHovered
                ? widget.iconColor.withValues(alpha: 0.6)
                : Colors.white.withValues(alpha: 0.14),
            width: _isHovered ? 1.5 : 1.0,
          ),
          boxShadow: _isHovered
              ? [
                  BoxShadow(
                    color: widget.iconColor.withValues(alpha: 0.12),
                    blurRadius: 15,
                  ),
                ]
              : const [],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: widget.iconColor,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: widget.iconColor.withValues(alpha: 0.4),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(widget.icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 11,
                      height: 1.25,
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
// STATS COUNTERS
// ============================================================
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
    final t = Theme.of(context).extension<AppTokens>()!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: t.royal.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: t.royal, size: 18),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              isStatic
                  ? Text(
                      staticTitle,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: t.text,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (titlePrefix.isNotEmpty)
                          Text(
                            titlePrefix,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: t.text,
                            ),
                          ),
                        _AnimatedCountText(
                          target: targetValue,
                          textStyle: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: t.text,
                          ),
                        ),
                        if (titleSuffix.isNotEmpty)
                          Text(
                            titleSuffix,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: t.text,
                            ),
                          ),
                      ],
                    ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: t.gray,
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
  late Animation<double> _animation;
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1800),
      vsync: this,
    );
    _animation = Tween<double>(
      begin: 0,
      end: widget.target.toDouble(),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutExpo));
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
      builder: (context, child) {
        return Text(
          _animation.value.toInt().toString(),
          style: widget.textStyle,
        );
      },
    );
  }
}

class _StatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      width: 1,
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      color: t.border.withValues(alpha: 0.6),
    );
  }
}

// ============================================================
// RIGHT SIDE — LOGIN SELECTION CARD (OVERFLOW SAFE)
// ============================================================
class _PortalCard extends StatelessWidget {
  const _PortalCard({required this.onSelect});

  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      width: 420,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: t.border.withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 40,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: t.royal.withValues(alpha: 0.15),
                    width: 2,
                  ),
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/school_logo.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: t.text,
                  ),
                  children: [
                    const TextSpan(text: 'Welcome to '),
                    TextSpan(
                      text: 'EduManage',
                      style: TextStyle(color: t.royal),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Please select your role to continue',
                style: TextStyle(
                  fontSize: 13,
                  color: t.gray,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 24),

              // Role selection list
              _InteractiveRoleTile(
                icon: Icons.admin_panel_settings_rounded,
                gradient: [t.navy, t.royal],
                title: 'Administrator',
                subtitle: 'Full access to all modules, settings & management.',
                onTap: () => onSelect('admin'),
              ),
              const SizedBox(height: 12),
              _InteractiveRoleTile(
                icon: Icons.co_present_rounded,
                gradient: [t.royal, t.royalLight],
                title: 'Teacher',
                subtitle: 'Manage classes, attendance, marks & timetable.',
                onTap: () => onSelect('teacher'),
              ),
              const SizedBox(height: 12),
              _InteractiveRoleTile(
                icon: Icons.school_rounded,
                gradient: [t.green, Color.lerp(t.green, t.royal, 0.45)!],
                title: 'Student',
                subtitle: 'View your progress, attendance, fees & messages.',
                onTap: () => onSelect('student'),
              ),

              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_outline_rounded, size: 13, color: t.gray),
                  const SizedBox(width: 6),
                  Text(
                    'Each role requires its own authorized login',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: t.gray,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _HelpTile(t: t),
            ],
          ),
        ),
      ),
    );
  }
}

class _InteractiveRoleTile extends StatefulWidget {
  const _InteractiveRoleTile({
    required this.icon,
    required this.gradient,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final List<Color> gradient;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  State<_InteractiveRoleTile> createState() => _InteractiveRoleTileState();
}

class _InteractiveRoleTileState extends State<_InteractiveRoleTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final accent = widget.gradient.first;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOutCubic,
          transform: _isHovered
              ? (Matrix4.identity()..translate(6.0, 0.0, 0.0))
              : Matrix4.identity(),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _isHovered ? t.bg2 : t.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _isHovered ? accent : t.border.withValues(alpha: 0.7),
              width: _isHovered ? 1.6 : 1.0,
            ),
            boxShadow: _isHovered
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.12),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : const [],
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: widget.gradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(widget.icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.subtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: t.gray,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: _isHovered ? accent : t.bg2,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 14,
                  color: _isHovered ? Colors.white : t.gray,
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

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {},
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: t.royal.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(Icons.headset_mic_rounded, size: 18, color: t.royal),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Need help?',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: t.royal,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Contact School Administrator',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: t.royal.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: t.royal, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
