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

    // NOTE: the old always-visible topbar (bell + name/role chip) was removed
    // from here — each page (e.g. DashboardPage) now renders its own
    // notification bell + profile menu inline in its header row, so keeping
    // a second one here duplicated it. On narrow screens we still need SOME
    // way to open the drawer, so a lone hamburger button is kept, shown only
    // when there's no permanent sidebar.
    final content = Column(
      children: [
        if (!isWide) _MenuBarOnly(),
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

/// Just the hamburger button + a divider under it, for narrow screens where
/// the sidebar is a Drawer instead of being permanently visible. Replaces the
/// old full [_TopBar] (which also had the notification bell + user chip —
/// removed since pages now render their own).
class _MenuBarOnly extends StatelessWidget {
  const _MenuBarOnly();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Column(
      children: [
        SizedBox(
          height: 56,
          child: Row(
            children: [
              Builder(
                builder: (context) => IconButton(
                  icon: Icon(Icons.menu_rounded, color: t.text),
                  tooltip: 'Menu',
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: t.border),
      ],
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
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );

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
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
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
                child: Icon(
                  Icons.school_rounded,
                  color: t.sidebarLogoColor,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'EduManage',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: t.sidebarBrandColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'School Portal',
                      style: TextStyle(fontSize: 11, color: t.sidebarTextLt),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: t.sidebarBorder),
        Expanded(
          child: AppSidebarNav(role: user.role, base: base, location: location),
        ),
        Divider(height: 1, color: t.sidebarBorder),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              hoverColor: t.sidebarHover,
              onTap: onSignOut,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, color: t.sidebarText, size: 20),
                    const SizedBox(width: 14),
                    Text(
                      'Sign out',
                      style: TextStyle(
                        color: t.sidebarText,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
