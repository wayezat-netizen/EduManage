/// The persistent shell — sidebar + topbar — that wraps every in-app page.
/// Built once and driven by [AppNav], so all four roles share this chrome.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_tokens.dart';
import '../../features/auth/domain/entities/app_user.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';
import 'nav_config.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.user, required this.child});

  final AppUser user;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final base = AppNav.shellBase(user.role);
    final location = GoRouterState.of(context).uri.path;

    return Scaffold(
      body: Row(
        children: [
          // ── Sidebar ──────────────────────────────────────────────────────
          Container(
            width: 260,
            color: t.sidebarBg,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Icon(Icons.school_rounded, color: t.royal),
                      const SizedBox(width: 10),
                      Text(
                        'EduManage',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: t.text,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: t.border),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      for (final entry in AppNav.forRole(user.role))
                        ..._buildEntry(context, t, base, location, entry),
                    ],
                  ),
                ),
                Divider(height: 1, color: t.border),
                // Transparent Material so the ListTile's ink/hover paints over
                // the sidebar's colored container instead of being swallowed.
                Material(
                  type: MaterialType.transparency,
                  child: ListTile(
                    leading: Icon(Icons.logout_rounded, color: t.gray),
                    title: Text('Sign out', style: TextStyle(color: t.text)),
                    onTap: () =>
                        ref.read(authControllerProvider.notifier).signOut(),
                  ),
                ),
              ],
            ),
          ),
          VerticalDivider(width: 1, color: t.border),
          // ── Content ──────────────────────────────────────────────────────
          Expanded(
            child: Column(
              children: [
                _TopBar(user: user),
                Divider(height: 1, color: t.border),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildEntry(
    BuildContext context,
    AppTokens t,
    String base,
    String location,
    NavEntry entry,
  ) {
    switch (entry) {
      case NavLeaf(:final item):
        return [_navTile(context, t, base, location, item)];
      case NavSection(:final group):
        return [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Text(
              group.label.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: t.gray,
                letterSpacing: 0.5,
              ),
            ),
          ),
          for (final item in group.items)
            _navTile(context, t, base, location, item),
        ];
    }
  }

  Widget _navTile(
    BuildContext context,
    AppTokens t,
    String base,
    String location,
    NavItem item,
  ) {
    final fullPath = '$base/${item.path}';
    final active = location == fullPath;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Material(
        color: active ? t.sidebarActiveBg : Colors.transparent,
        borderRadius: BorderRadius.circular(t.radiusSm),
        child: InkWell(
          borderRadius: BorderRadius.circular(t.radiusSm),
          onTap: () => context.go(fullPath),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(
                  item.icon,
                  size: 20,
                  color: active ? t.sidebarActiveColor : t.gray,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: active ? t.sidebarActiveColor : t.text,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      height: 64,
      color: t.surface,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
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
