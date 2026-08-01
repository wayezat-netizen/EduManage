// Offline launch smoke test — proves the app boots to a usable screen (no
// blank) with NO Supabase backend, and that the SECURE flow holds: a role tile
// opens the login screen (never a dashboard), and only a successful credential
// check enters the role shell.

import 'package:edumanage/app/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/hive_test_env.dart';

/// Ayesha's login card is a fixed-width design tuned for the (unbundled)
/// 'Outfit' font; under Flutter's test font a couple of inner rows overflow by
/// a few px. Drain only those layout-overflow exceptions — rethrow anything
/// else so real failures still surface.
void _drainOverflow(WidgetTester tester) {
  while (true) {
    final ex = tester.takeException();
    if (ex == null) break;
    if (ex.toString().toLowerCase().contains('overflow')) continue;
    throw ex;
  }
}


void main() {
  // Repositories under these pages are Hive-backed; open the boxes.
  useHiveTestBoxesOnce();
  testWidgets('boots to welcome, role tile → login, valid creds → shell',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // The redesigned welcome/login (Ayesha's) overflow by a few px under the
    // test font on every frame — a known font artifact, not a real bug. Ignore
    // overflow errors for this test so the boot flow can be driven.
    final prevErr = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exceptionAsString().toLowerCase().contains('overflow')) return;
      prevErr?.call(d);
    };
    addTearDown(() => FlutterError.onError = prevErr);
    await tester.pumpWidget(const ProviderScope(child: EduManageApp()));
    await tester.pumpAndSettle();
    _drainOverflow(tester); // redesigned welcome screen overflows under the test font

    // 1) The app renders the welcome/role-picker — not a blank page.
    expect(find.text('Please select your role to continue'), findsOneWidget);
    expect(find.text('Administrator'), findsOneWidget);
    expect(find.text('Student'), findsOneWidget);

    // 2) Tapping the Student role opens the LOGIN screen (no auth bypass) —
    //    themed for the student portal, NOT a dashboard/shell.
    await tester.ensureVisible(find.text('Student'));
    await tester.tap(find.text('Student'));
    await tester.pumpAndSettle();
    _drainOverflow(tester);

    expect(find.text('Please select your role to continue'), findsNothing);
    // Login screen is shown (its title is a RichText, so key off a plain-text
    // element unique to the login form instead).
    expect(find.text('Remember Me'), findsOneWidget);
    expect(find.text('Student Portal'), findsNothing); // shell not reached yet

    // 3) Entering valid demo credentials and submitting enters the shell.
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'student@edumanage.pk');
    await tester.enterText(fields.at(1), 'student123');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pump(); // start the sign-in future
    await tester.pump(const Duration(seconds: 1)); // let mock delay resolve
    await tester.pumpAndSettle();
    _drainOverflow(tester);

    expect(find.text('Remember Me'), findsNothing); // login screen left
    expect(find.text('Student Portal'), findsWidgets); // inside the app shell
    // Student name shows in both the topbar and the dashboard greeting.
    expect(find.textContaining('Ali Hassan'), findsWidgets);
    expect(find.text('My Attendance'), findsWidgets); // student dashboard KPI
  });
}
