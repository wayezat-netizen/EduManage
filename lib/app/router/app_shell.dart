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
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              // sidebarActiveColor (not t.royal) so the logo icon pops against
              // the dark sidebar the same way the active pill does.
              Icon(Icons.school_rounded, color: t.sidebarActiveColor),
              const SizedBox(width: 10),
              Text(
                'EduManage',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  // FIX: was t.text (dark content-area color, invisible on
                  // navy bg) — now uses the sidebar-specific light token.
                  color: t.sidebarText,
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: t.sidebarHover),
        Expanded(
          child: AppSidebarNav(role: user.role, base: base, location: location),
        ),
        Divider(height: 1, color: t.sidebarHover),
        // Transparent Material so the ListTile's ink/hover paints over the
        // sidebar's colored container instead of being swallowed.
        Material(
          type: MaterialType.transparency,
          child: ListTile(
            // FIX: was t.gray / t.text (dark content-area colors) — now uses
            // the sidebar-specific light tokens so it matches the nav items.
            leading: Icon(Icons.logout_rounded, color: t.sidebarText),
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
          const Spacer(),
          Icon(Icons.notifications_none_rounded, color: t.gray),
          const SizedBox(width: 16),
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