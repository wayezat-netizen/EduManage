/// The persistent shell — sidebar + topbar — that wraps every in-app page.
/// Built once and driven by [AppNav], so all four roles share this chrome.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_tokens.dart';
import '../../features/auth/domain/entities/app_user.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';
import 'app_sidebar.dart';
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
                  child: AppSidebarNav(
                    role: user.role,
                    base: base,
                    location: location,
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
