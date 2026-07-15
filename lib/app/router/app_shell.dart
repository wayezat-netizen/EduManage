/// The persistent shell — sidebar + topbar — that wraps every in-app page.
/// Built once and driven by [AppNav], so all four roles share this chrome.
///
/// Responsive: on wide screens (≥ [_wideBreakpoint]) the sidebar is permanent;
/// on phones/tablets it collapses into a Drawer opened from a hamburger button,
/// so the app is usable at any width. Page changes cross-fade for a smooth feel
/// (honouring the platform "reduce motion" setting).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_tokens.dart';
import '../../features/auth/domain/entities/app_user.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';
import 'app_sidebar.dart';
import 'nav_config.dart';

/// At/above this width the sidebar is always visible; below it, it's a drawer.
const double _wideBreakpoint = 900;
const double _sidebarWidth = 260;

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.user, required this.child});

  final AppUser user;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final base = AppNav.shellBase(user.role);
    final location = GoRouterState.of(context).uri.path;
    final isWide = MediaQuery.sizeOf(context).width >= _wideBreakpoint;

    final sidebar = _SidebarContent(
      user: user,
      base: base,
      location: location,
      onSignOut: () => ref.read(authControllerProvider.notifier).signOut(),
    );

    final content = Column(
      children: [
        _TopBar(user: user, showMenuButton: !isWide),
        Divider(height: 1, color: t.border),
        // Cross-fade between pages keyed on the route so navigation feels smooth.
        Expanded(
          child: _AnimatedContent(location: location, child: child),
        ),
      ],
    );

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(
              width: _sidebarWidth,
              child: Material(color: t.sidebarBg, child: sidebar),
            ),
            VerticalDivider(width: 1, color: t.border),
            Expanded(child: content),
          ],
        ),
      );
    }

    return Scaffold(
      drawer: Drawer(
        width: _sidebarWidth,
        backgroundColor: t.sidebarBg,
        child: sidebar,
      ),
      body: content,
    );
  }
}

/// Fades the routed page in whenever the location changes. Only ever holds the
/// CURRENT page (never two at once), so it can't collide with pages that use
/// GlobalKeys (forms). Falls back to an instant swap under "reduce motion".
class _AnimatedContent extends StatefulWidget {
  const _AnimatedContent({required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  State<_AnimatedContent> createState() => _AnimatedContentState();
}

class _AnimatedContentState extends State<_AnimatedContent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1,
  );
  late final Animation<double> _fade =
      CurvedAnimation(parent: _controller, curve: Curves.easeOut);

  @override
  void didUpdateWidget(covariant _AnimatedContent old) {
    super.didUpdateWidget(old);
    if (old.location != widget.location) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return widget.child;
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.012),
          end: Offset.zero,
        ).animate(_fade),
        child: widget.child,
      ),
    );
  }
}

class _SidebarContent extends StatelessWidget {
  const _SidebarContent({
    required this.user,
    required this.base,
    required this.location,
    required this.onSignOut,
  });

  final AppUser user;
  final String base;
  final String location;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [t.sidebarLogoStart, t.sidebarLogoEnd],
                  ),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(Icons.school_rounded, color: t.sidebarLogoColor, size: 21),
              ),
              const SizedBox(width: 11),
              Text(
                'EduManage',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: t.sidebarBrandColor,
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: t.sidebarBorder),
        Expanded(
          child: AppSidebarNav(role: user.role, base: base, location: location),
        ),
        Divider(height: 1, color: t.sidebarFootBorder),
        // Transparent Material so the ListTile's ink/hover paints over the
        // sidebar's colored container instead of being swallowed.
        Material(
          type: MaterialType.transparency,
          child: ListTile(
            leading: Icon(Icons.logout_rounded, color: t.sidebarTextLt),
            title: Text('Sign out', style: TextStyle(color: t.sidebarText)),
            onTap: onSignOut,
          ),
        ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.user, required this.showMenuButton});
  final AppUser user;
  final bool showMenuButton;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      height: 64,
      color: t.surface,
      padding: EdgeInsets.only(left: showMenuButton ? 8 : 24, right: 24),
      child: Row(
        children: [
          if (showMenuButton)
            Builder(
              builder: (context) => IconButton(
                icon: Icon(Icons.menu_rounded, color: t.text),
                tooltip: 'Menu',
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          // Search field (visual affordance; wired to real search in a later
          // phase). Hidden on very narrow screens to avoid crowding.
          if (MediaQuery.sizeOf(context).width >= 640)
            Container(
              width: 280,
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 13),
              decoration: BoxDecoration(
                color: t.bg,
                borderRadius: BorderRadius.circular(t.radiusSm),
                border: Border.all(color: t.border),
              ),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, size: 18, color: t.grayLt),
                  const SizedBox(width: 9),
                  Text(
                    'Search students, staff, fees…',
                    style: TextStyle(color: t.grayLt, fontSize: 13),
                  ),
                ],
              ),
            ),
          const Spacer(),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.circular(t.radiusSm),
              border: Border.all(color: t.border),
            ),
            child: Icon(Icons.notifications_none_rounded, color: t.gray, size: 20),
          ),
          const SizedBox(width: 14),
          CircleAvatar(
            radius: 16,
            backgroundColor: t.royal,
            child: Text(
              user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?',
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
          const SizedBox(width: 10),
          // Hide the name/role text on very narrow screens to avoid overflow.
          if (MediaQuery.sizeOf(context).width >= 420)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  user.fullName,
                  style: TextStyle(
                    color: t.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  user.role.value,
                  style: TextStyle(color: t.gray, fontSize: 11),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
