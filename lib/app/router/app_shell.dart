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

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/theme_controller.dart';
import '../../features/auth/domain/entities/app_user.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';
import 'app_sidebar.dart';
import 'nav_config.dart';
import 'nav_bar_styles.dart';

/// At/above this width the sidebar is always visible; below it, it's a drawer.
const double _wideBreakpoint = 900;
const double _sidebarWidth = 260;

/// Width of the collapsed icon rail (logo, icon tiles, avatar).
const double _railWidth = 84;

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
    final collapsed = ref.watch(sidebarCollapsedProvider);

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
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: NavBarStyles.sidebarGradient,
            ),
          ),
          child: Row(
            children: [
              // Sidebar glides between the full menu and the icon rail.
              AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: const Cubic(0.2, 0.0, 0.0, 1.0),
                width: collapsed ? _railWidth : _sidebarWidth,
                color: Colors.transparent,
                child: sidebar,
              ),
              // The content is always an inset, rounded sheet floating on the
              // dark chrome — it used to square off edge-to-edge, which is what
              // made the app read as a plain admin template.
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: const Cubic(0.2, 0.0, 0.0, 1.0),
                  margin: const EdgeInsets.fromLTRB(0, 14, 14, 14),
                  decoration: BoxDecoration(
                    color: t.bg,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(28),
                      bottomLeft: Radius.circular(28),
                      topRight: Radius.circular(20),
                      bottomRight: Radius.circular(20),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 24,
                        offset: const Offset(-6, 0),
                        spreadRadius: -4,
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: content,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      // In the drawer there's nothing to gain from the rail — it's already an
      // overlay — so force the expanded menu regardless of the desktop state.
      drawer: Drawer(
        width: _sidebarWidth,
        backgroundColor: t.sidebarBg,
        child: ProviderScope(
          overrides: [sidebarCollapsedProvider.overrideWith((ref) => false)],
          child: sidebar,
        ),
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
    duration: const Duration(milliseconds: 340),
    value: 1,
  );
  // Opacity settles first so the page is readable while it is still travelling.
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.7, curve: Curves.easeOut),
  );
  // Motion uses Material's emphasized-decelerate: arrives fast, lands soft.
  late final Animation<double> _settle = CurvedAnimation(
    parent: _controller,
    curve: const Cubic(0.05, 0.7, 0.1, 1.0),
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
          begin: const Offset(0, 0.022),
          end: Offset.zero,
        ).animate(_settle),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.985, end: 1).animate(_settle),
          alignment: Alignment.topCenter,
          child: widget.child,
        ),
      ),
    );
  }
}

class _SidebarContent extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final collapsed = ref.watch(sidebarCollapsedProvider);
    final String rolePortal = user.role == AppRole.admin
        ? 'Admin Portal'
        : user.role == AppRole.teacher
        ? 'Teacher Portal'
        : user.role == AppRole.student
        ? 'Student Portal'
        : 'Finance Portal';

    return Stack(
      children: [
        // Sidebar bottom waves decoration (Mockup 1 Leftmost)
        if (!collapsed)
          Positioned.fill(
            child: const CustomPaint(
              painter: SidebarWavePainter(color: Color(0xFF3B82F6)),
            ),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hamburger — collapses the sidebar to the icon rail and back.
            // Sits above the identity so it holds the same spot in both states.
            Padding(
              padding: EdgeInsets.fromLTRB(
                collapsed ? 0 : 12,
                14,
                collapsed ? 0 : 12,
                0,
              ),
              child: Row(
                mainAxisAlignment: collapsed
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  Tooltip(
                    message: collapsed ? 'Expand menu' : 'Collapse menu',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => ref
                          .read(sidebarCollapsedProvider.notifier)
                          .update((state) => !state),
                      child: Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.10),
                          ),
                        ),
                        child: _MenuBars(collapsed: collapsed),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16, 18, 16, collapsed ? 12 : 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    width: collapsed ? 44 : 76,
                    height: collapsed ? 44 : 76,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                      image: DecorationImage(
                        image: AssetImage('assets/images/school_logo.png'),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  if (!collapsed) ...[
                    const SizedBox(height: 12),
                    Text(
                      rolePortal,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (!collapsed)
              Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
            Expanded(
              child: AppSidebarNav(
                role: user.role,
                base: base,
                location: location,
              ),
            ),

            // Reference UI Toggle Switch
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: collapsed ? 12.0 : 16.0,
                vertical: 6.0,
              ),
              child: Material(
                color: collapsed
                    ? Colors.transparent
                    : Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: () {
                    ref
                        .read(referenceUiProvider.notifier)
                        .update((state) => !state);
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: collapsed ? 8.0 : 12.0,
                      horizontal: collapsed ? 0.0 : 12.0,
                    ),
                    child: collapsed
                        ? const Center(
                            child: Tooltip(
                              message: 'Switch to Default UI',
                              child: Icon(
                                Icons.toggle_on_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                          )
                        : const Row(
                            children: [
                              Icon(
                                Icons.toggle_off_rounded,
                                color: Colors.white70,
                                size: 24,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Reference UI Mode',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),

            // Bottom profile card
            Padding(
              padding: EdgeInsets.fromLTRB(12, 4, 12, collapsed ? 16 : 14),
              child: _SidebarProfileCard(
                user: user,
                onSignOut: onSignOut,
                collapsed: collapsed,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The three-bar menu glyph. The bars animate between even (expanded) and a
/// stepped, right-tapered set (collapsed), so the button reads as a state
/// rather than a static icon.
class _MenuBars extends StatelessWidget {
  const _MenuBars({required this.collapsed});

  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    Widget bar(double width) => AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: const Cubic(0.2, 0.0, 0.0, 1.0),
      width: width,
      height: 2,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(2),
      ),
    );

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        bar(18),
        const SizedBox(height: 4),
        bar(collapsed ? 10 : 18),
        const SizedBox(height: 4),
        bar(collapsed ? 14 : 18),
      ],
    );
  }
}

/// The sidebar's footer identity card — avatar, name, role and an overflow
/// menu holding Sign out.
class _SidebarProfileCard extends StatelessWidget {
  const _SidebarProfileCard({
    required this.user,
    required this.onSignOut,
    required this.collapsed,
  });

  final AppUser user;
  final VoidCallback onSignOut;
  final bool collapsed;

  String get _initials {
    final parts = user.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    if (collapsed) {
      return Material(
        color: NavBarStyles.profileBg,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: NavBarStyles.profileBorder, width: 1.2),
          ),
          child: PopupMenuButton<String>(
            tooltip: 'Profile settings',
            offset: const Offset(0, -8),
            position: PopupMenuPosition.over,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (v) {
              if (v == 'signout') onSignOut();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'signout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, size: 18),
                    SizedBox(width: 10),
                    Text('Sign out'),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(
                      0xFF2563EB,
                    ), // Vibrant blue avatar bg from mockup 1
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    _initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: NavBarStyles.profileBg,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: NavBarStyles.profileBorder, width: 1.2),
        ),
        child: PopupMenuButton<String>(
          tooltip: '',
          offset: const Offset(0, -8),
          position: PopupMenuPosition.over,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          onSelected: (v) {
            if (v == 'signout') onSignOut();
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: 'signout',
              child: Row(
                children: [
                  Icon(Icons.logout_rounded, size: 18),
                  SizedBox(width: 10),
                  Text('Sign out'),
                ],
              ),
            ),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(
                      0xFF2563EB,
                    ), // Vibrant blue avatar bg from mockup 1
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    _initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        user.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.role == AppRole.admin
                            ? 'Administrator'
                            : '${user.role.value[0].toUpperCase()}'
                                  '${user.role.value.substring(1)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: NavBarStyles.sidebarTextMutedColor,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 3),
                      // FIX: removed `const` from this Row — a Container has
                      // no const constructor, so wrapping it in a const Row
                      // caused "Cannot invoke a non-'const' constructor
                      // where a const expression is expected."
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: NavBarStyles.onlineIndicatorColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Text(
                            'Online',
                            style: TextStyle(
                              color: NavBarStyles.sidebarTextMutedColor,
                              fontSize: 9.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_up_rounded,
                  size: 18,
                  color: NavBarStyles.sidebarTextMutedColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
