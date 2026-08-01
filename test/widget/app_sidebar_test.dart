// Widget test for the reusable expandable sidebar (AppSidebarNav) — verifies
// the accordion behavior: sections start collapsed, tapping a header reveals
// its children, tapping again collapses, and opening a second section closes
// the first (single-open accordion). Tapping only section HEADERS keeps this
// router-free (headers call onToggle, not context.go).

import 'package:edumanage/app/router/app_sidebar.dart';
import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/core/theme/app_themes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

void main() {
  // Repositories under these pages are Hive-backed; open the boxes.
  useHiveTestBoxesOnce();
  // The sidebar reads providers (notice badges etc.), so it needs a scope.
  Widget harness(String location) => ProviderScope(
        child: MaterialApp(
          theme: AppThemes.themeFor(AppThemeId.cleanBlue),
          home: Scaffold(
            body: SizedBox(
              width: 260,
              child: AppSidebarNav(
                role: AppRole.admin,
                base: '/admin',
                location: location,
              ),
            ),
          ),
        ),
      );

  testWidgets('sections are collapsed until their header is tapped',
      (tester) async {
    tester.view.physicalSize = const Size(600, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Start on a top-level leaf so no section auto-expands.
    await tester.pumpWidget(harness('/admin/dashboard'));
    await tester.pumpAndSettle();

    // Section header shows; its child does not yet.
    expect(find.text('Students'), findsOneWidget);
    expect(find.text('Registration'), findsNothing);

    // Tap the Students header → children appear.
    await tester.tap(find.text('Students'));
    await tester.pumpAndSettle();
    expect(find.text('Registration'), findsOneWidget);
    expect(find.text('Admission'), findsOneWidget);

    // Open a second section → the first closes (single-open accordion). The
    // Junior examination system is a section with a Marks Entry child.
    await tester.tap(find.text('Junior'));
    await tester.pumpAndSettle();
    expect(find.text('Registration'), findsNothing);
    expect(find.text('Marks Entry'), findsOneWidget);

    // Tap the open section's header again → it collapses.
    await tester.tap(find.text('Junior'));
    await tester.pumpAndSettle();
    expect(find.text('Marks Entry'), findsNothing);
  });

  testWidgets('the section owning the active route is auto-expanded',
      (tester) async {
    tester.view.physicalSize = const Size(600, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Deep-link into a route inside the Junior examination section.
    await tester.pumpWidget(harness('/admin/junior-marks'));
    await tester.pumpAndSettle();

    // Its parent section is open on load, so the active child is visible.
    expect(find.text('Marks Entry'), findsOneWidget);
    // A different section stays collapsed.
    expect(find.text('Registration'), findsNothing);
  });
}
