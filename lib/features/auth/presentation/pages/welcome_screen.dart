import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_tokens.dart';

/// EduManage — Welcome / Role-Selection Portal.
///
/// Split-panel portal: a rich blue gradient hero panel on the left (badge,
/// gradient headline, description, frosted feature pills, trust line) and a
/// white card on the right holding the three role options. Each role tile only
/// navigates to `/login` — this screen never authenticates. Auth and role
/// scoping are handled by the app's auth controller + router redirect.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _goToLogin(BuildContext context, String role) {
    // The selected role is carried to the login screen as a query param so it
    // themes itself for that portal. Auth still happens on the login screen.
    context.go('/login?role=$role');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Shared background photo behind the floating panels.
          Image.asset('assets/images/login_bg.jpg', fit: BoxFit.cover),
          // Layered brand scrim for depth + white-card contrast.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  t.navy.withValues(alpha: 0.72),
                  t.royal.withValues(alpha: 0.48),
                  t.navy.withValues(alpha: 0.66),
                ],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 940;
                return SingleChildScrollView(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isWide ? 40 : 20,
                        vertical: 32,
                      ),
                      child: _Entrance(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1180),
                          child: isWide
                              ? IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      const Expanded(
                                          flex: 6, child: _HeroPanel()),
                                      const SizedBox(width: 28),
                                      Expanded(
                                        flex: 5,
                                        child: _PortalCard(
                                          onSelect: (r) =>
                                              _goToLogin(context, r),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Column(
                                  children: [
                                    const _HeroPanel(),
                                    const SizedBox(height: 24),
                                    _PortalCard(
                                      onSelect: (r) => _goToLogin(context, r),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// One-shot fade + rise so the portal feels alive on load.
class _Entrance extends StatelessWidget {
  const _Entrance({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Opacity(
        opacity: v.clamp(0, 1),
        child: Transform.translate(offset: Offset(0, (1 - v) * 24), child: child),
      ),
      child: child,
    );
  }
}

/// Soft radial glow used to add depth inside the hero panel.
class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// LEFT — blue gradient hero panel
// ============================================================
class _HeroPanel extends StatelessWidget {
  const _HeroPanel();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final wide = MediaQuery.sizeOf(context).width >= 940;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        boxShadow: [
          BoxShadow(
            color: t.navy.withValues(alpha: 0.45),
            blurRadius: 50,
            offset: const Offset(0, 28),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // Base gradient.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      t.navy,
                      Color.lerp(t.navy, t.royal, 0.6)!,
                      t.royal,
                    ],
                  ),
                ),
              ),
            ),
            // Decorative glows.
            Positioned(
              top: -70,
              right: -50,
              child: _Glow(size: 300, color: t.royalLight.withValues(alpha: 0.40)),
            ),
            Positioned(
              bottom: -90,
              left: -60,
              child: _Glow(size: 340, color: t.gold.withValues(alpha: 0.22)),
            ),
            Padding(
              padding: EdgeInsets.all(wide ? 48 : 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Badge(),
                  const SizedBox(height: 28),
                  // Gradient shimmer headline.
                  ShaderMask(
                    shaderCallback: (rect) => LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Colors.white, t.royalLight],
                    ).createShader(rect),
                    child: Text(
                      'Manage every\ncorner of your\nschool, smarter.',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: wide ? 50 : 36,
                        height: 1.08,
                        letterSpacing: -1.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: 520,
                    child: Text(
                      'EduManage brings students, teachers, parents, attendance, '
                      'fees, exams, and timetables into one elegant dashboard — '
                      'giving your school a professional edge.',
                      style: TextStyle(
                        fontSize: 15.5,
                        height: 1.6,
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  const _FeaturePill(label: 'Secure role-based access'),
                  const SizedBox(height: 14),
                  const _FeaturePill(label: 'Live attendance & fee data'),
                  const SizedBox(height: 14),
                  const _FeaturePill(label: 'Students, teachers & staff'),
                  const SizedBox(height: 30),
                  _TrustLine(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.shield_rounded, color: Colors.white, size: 16),
          const SizedBox(width: 8),
          Text(
            "Pakistan's #1 School ERP Platform",
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.95),
              fontWeight: FontWeight.w700,
              fontSize: 13,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  const _FeaturePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.14),
            Colors.white.withValues(alpha: 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [t.green, Color.lerp(t.green, Colors.black, 0.2)!],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: t.green.withValues(alpha: 0.5),
                  blurRadius: 10,
                ),
              ],
            ),
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 14),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrustLine extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(
            5,
            (_) => const Icon(Icons.star_rounded,
                color: Color(0xFFFFC24B), size: 18),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            'Loved by 1,200+ students & staff',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// RIGHT — white portal card with the three role options
// ============================================================
class _PortalCard extends StatelessWidget {
  const _PortalCard({required this.onSelect});

  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(34),
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: t.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 60,
                offset: const Offset(0, 30),
              ),
              BoxShadow(
                color: t.navy.withValues(alpha: 0.10),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [t.royal, t.navy],
                  ),
                  borderRadius: BorderRadius.circular(17),
                  boxShadow: [
                    BoxShadow(
                      color: t.royal.withValues(alpha: 0.45),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(Icons.school_rounded,
                    color: Colors.white, size: 30),
              ),
              const SizedBox(height: 20),
              Text(
                'EduManage',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: t.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Select your role to sign in',
                style: TextStyle(fontSize: 14, color: t.gray),
              ),
              const SizedBox(height: 26),
              _RoleTile(
                icon: Icons.admin_panel_settings_outlined,
                gradient: [t.navy, t.royal],
                title: 'Administrator',
                subtitle: 'Full access · Finance · Settings · All Modules',
                onTap: () => onSelect('admin'),
              ),
              const SizedBox(height: 14),
              _RoleTile(
                icon: Icons.co_present_outlined,
                gradient: [t.royal, t.royalLight],
                title: 'Teacher',
                subtitle: 'Classes · Attendance · Marks · Timetable',
                onTap: () => onSelect('teacher'),
              ),
              const SizedBox(height: 14),
              _RoleTile(
                icon: Icons.school_outlined,
                gradient: [t.green, Color.lerp(t.green, t.royal, 0.4)!],
                title: 'Student',
                subtitle: 'My progress · Fees · Attendance · Messages',
                onTap: () => onSelect('student'),
              ),
              const SizedBox(height: 22),
              Center(
                child: Text(
                  'Each role requires its own authorized login',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: t.gray),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleTile extends StatefulWidget {
  const _RoleTile({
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
  State<_RoleTile> createState() => _RoleTileState();
}

class _RoleTileState extends State<_RoleTile> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final accent = widget.gradient.first;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          transform: _hovering
              ? (Matrix4.identity()..translateByDouble(6, 0, 0, 1))
              : Matrix4.identity(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: _hovering ? t.bg2 : t.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _hovering ? accent : t.border,
              width: _hovering ? 1.6 : 1.2,
            ),
            boxShadow: _hovering
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.18),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : const [],
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: widget.gradient,
                  ),
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(widget.icon, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.subtitle,
                      style: TextStyle(fontSize: 12, color: t.gray),
                    ),
                  ],
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: _hovering ? accent : t.bg2,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: _hovering ? Colors.white : t.gray,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}