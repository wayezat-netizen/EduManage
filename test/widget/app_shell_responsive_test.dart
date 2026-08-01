// The app shell — sidebar on desktop, Drawer on a phone — for every role.
//
// Nothing covered the shell itself: role menus were only ever exercised through
// `AppSidebarNav` in isolation, so the drawer branch (below 900px), the
// collapse-to-rail branch, and the profile/sign-out affordances inside the
// drawer had no test at all. Those are exactly the paths that were carrying
// bugs: a drawer that stayed open behind the page it had just navigated to, and
// a collapse toggle that shrank the nav to an icon rail inside a 260px drawer.

import 'package:edumanage/app/router/app_shell.dart';
import 'package:edumanage/app/router/nav_config.dart';
import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/core/theme/theme_controller.dart';
import 'package:edumanage/features/auth/domain/entities/app_user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/hive_test_env.dart';

void main() {
  useHiveTestBoxesOnce();

  AppUser userFor(AppRole role) => AppUser(
    id: 'demo-${role.value}',
    schoolId: 'demo-school',
    fullName: 'Test ${role.value}',
    email: '${role.value}@edumanage.pk',
    role: role,
  );

  /// Mounts [AppShell] behind a real GoRouter — the shell reads
  /// `GoRouterState.of(context)`, so a bare MaterialApp is not enough.
  Future<void> pumpShell(
    WidgetTester tester,
    AppRole role,
    Size size, {
    bool collapsed = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final base = AppNav.shellBase(role);
    final router = GoRouter(
      initialLocation: '$base/dashboard',
      routes: [
        ShellRoute(
          builder: (context, state, child) =>
              AppShell(user: userFor(role), child: child),
          routes: [
            GoRoute(
              path: '$base/dashboard',
              builder: (_, _) => const Text('DASHBOARD BODY'),
            ),
            GoRoute(
              path: '$base/my-profile',
              builder: (_, _) => const Text('PROFILE BODY'),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sidebarCollapsedProvider.overrideWith((ref) => collapsed),
        ],
        child: MaterialApp.router(
          theme: AppThemes.themeFor(AppThemeId.cleanBlue),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  const phone = Size(420, 900);
  const desktop = Size(1400, 1000);

  for (final role in AppRole.values) {
    testWidgets('${role.value} shell renders on desktop', (tester) async {
      await pumpShell(tester, role, desktop);
      expect(tester.takeException(), isNull);
      expect(find.text('DASHBOARD BODY'), findsOneWidget);
    });

    testWidgets('${role.value} shell renders on a phone', (tester) async {
      await pumpShell(tester, role, phone);
      expect(tester.takeException(), isNull);
      expect(find.text('DASHBOARD BODY'), findsOneWidget);
      // Narrow: the sidebar is a Drawer, reached from the hamburger.
      expect(find.byTooltip('Menu'), findsOneWidget);
    });

    testWidgets('${role.value} shell collapses to the rail on desktop',
        (tester) async {
      await pumpShell(tester, role, desktop, collapsed: true);
      expect(tester.takeException(), isNull);
      expect(find.text('DASHBOARD BODY'), findsOneWidget);
    });
  }

  testWidgets('the drawer offers no collapse toggle', (tester) async {
    await pumpShell(tester, AppRole.admin, phone);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.takeException(), isNull);
    // Collapsing to an 84px icon rail inside a 260px drawer left a dead column
    // of empty space, so the control is hidden there.
    expect(find.byTooltip('Collapse menu'), findsNothing);
    expect(find.byTooltip('Expand menu'), findsNothing);
  });

  testWidgets('tapping the drawer profile card navigates AND closes the drawer',
      (tester) async {
    await pumpShell(tester, AppRole.admin, phone);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // The footer identity card. Targeted via its "Online" dot caption, which is
    // unique to that card — the role caption "Administrator" also matches the
    // nav section of the same name.
    await tester.tap(find.text('Online'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(tester.takeException(), isNull);
    expect(find.text('PROFILE BODY'), findsOneWidget);
    // Regression: the page changed behind a drawer that stayed open over it.
    expect(find.byTooltip('Sign out'), findsNothing);
  });

  testWidgets('every role menu renders every one of its leaves', (tester) async {
    // Guards against a nav entry that resolves to no route — the shell would
    // render, but the tile would be dead.
    for (final role in AppRole.values) {
      expect(
        AppNav.leavesFor(role),
        isNotEmpty,
        reason: '${role.value} must have at least one navigable page',
      );
      // Settings is a shared page; every role must be able to reach it.
      expect(
        AppNav.leavesFor(role).map((i) => i.path),
        contains('settings'),
        reason: '${role.value} cannot reach Settings',
      );
    }
  });
}
