// Router-level test for the Finance surface, which lives under the ADMIN
// dashboard (it is an admin module, not a separate login). Drives the REAL
// app + GoRouter (login → shell → sidebar navigation) — the coverage the
// page-level widget tests deliberately bypass, and the class of test that
// catches nav_config↔app_router._pageFor path mismatches.
//
// It walks EVERY item in the admin "Fees & Finance" section plus the top-level
// Transport leaf, asserting each resolves to its real page and never the
// FeaturePlaceholder ("...scaffolded and ready to build").

import 'package:edumanage/app/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void _drainOverflow(WidgetTester tester) {
  while (true) {
    final ex = tester.takeException();
    if (ex == null) break;
    if (ex.toString().toLowerCase().contains('overflow')) continue;
    throw ex;
  }
}

Future<void> _tap(WidgetTester tester, String label) async {
  final finder = find.text(label);
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
  _drainOverflow(tester);
}

const _placeholder = 'This module is scaffolded and ready to build.';

void main() {
  testWidgets(
      'Admin dashboard: every Fees & Finance item + Transport opens its real page',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Boot + sign in as admin.
    final prevErr = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exceptionAsString().toLowerCase().contains('overflow')) return;
      prevErr?.call(d);
    };
    addTearDown(() => FlutterError.onError = prevErr);
    await tester.pumpWidget(const ProviderScope(child: EduManageApp()));
    await tester.pumpAndSettle();
    _drainOverflow(tester); // redesigned welcome screen overflows under the test font
    await tester.ensureVisible(find.text('Administrator'));
    await tester.tap(find.text('Administrator'));
    await tester.pumpAndSettle();
    _drainOverflow(tester);
    final creds = find.byType(TextField);
    await tester.enterText(creds.at(0), 'admin@edumanage.pk');
    await tester.enterText(creds.at(1), 'admin123');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    _drainOverflow(tester);
    expect(find.text('School Portal'), findsOneWidget); // inside the admin shell

    // Expand the "Fees & Finance" accordion, then open each child in turn.
    // Each entry: (sidebar label, a line unique to that page).
    await _tap(tester, 'Fees & Finance');

    const financeItems = <(String, String)>[
      ('New Admission', 'Newly admitted students that still need a fee plan.'),
      ('List of New Classes', 'Classes that still need a fee plan.'),
      ('Class Fee Plan', 'Default fee schedules applied per class.'),
      (
        'Student Fee Plan',
        'Per-student fee overrides and installment schedules.'
      ),
      ('Challan', 'Issue, track, and settle student fee challans.'),
      ('Scholarship', 'Award and track student scholarships.'),
      ('Scholarships Given', 'Review, approve, or reject awarded scholarships.'),
      (
        'Complete Fee Reports',
        'School-wide financial reporting.'
      ),
      ('Yearly Reports', 'Fee income summarised per academic year.'),
    ];

    for (final (label, pageMarker) in financeItems) {
      await _tap(tester, label);
      expect(
        find.text(pageMarker),
        findsOneWidget,
        reason: 'Fees & Finance → "$label" should open its real page',
      );
      expect(
        find.text(_placeholder),
        findsNothing,
        reason: '"$label" must not fall through to FeaturePlaceholder',
      );
    }

    // Transport is a separate top-level admin leaf (not inside Fees & Finance).
    await _tap(tester, 'Transport');
    expect(find.text('Bus routes and student assignments.'), findsOneWidget);
    expect(find.text('North Loop'), findsOneWidget);
    expect(find.text(_placeholder), findsNothing);
  });
}
