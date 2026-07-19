// Router-level test for the admin Staff module. Drives the REAL app + GoRouter:
// admin logs in, opens the Staff Dashboard, and clicks a staff member's name —
// asserting it resolves to the read-only Teacher Detail page (the route that
// regressed with "no routes for location: /admin/staff/detail/staff-1").

import 'package:edumanage/app/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void _drain(WidgetTester tester) {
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
  _drain(tester);
}

void main() {
  testWidgets('Admin: clicking a staff name opens the Teacher Detail page',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 1900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final prevErr = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exceptionAsString().toLowerCase().contains('overflow')) return;
      prevErr?.call(d);
    };
    addTearDown(() => FlutterError.onError = prevErr);
    await tester.pumpWidget(const ProviderScope(child: EduManageApp()));
    await tester.pumpAndSettle();
    _drain(tester); // redesigned welcome screen overflows under the test font
    await tester.ensureVisible(find.text('Administrator'));
    await tester.tap(find.text('Administrator'));
    await tester.pumpAndSettle();
    _drain(tester);
    final creds = find.byType(TextField);
    await tester.enterText(creds.at(0), 'admin@edumanage.pk');
    await tester.enterText(creds.at(1), 'admin123');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    _drain(tester);
    expect(find.text('School Portal'), findsOneWidget);

    // Staff group → Staff Dashboard.
    await _tap(tester, 'Staff');
    await _tap(tester, 'Staff Dashboard');
    expect(find.text('Headcount across posts and status.'), findsOneWidget);

    // Click a seeded staff member's name → the Teacher Detail route resolves.
    await _tap(tester, 'Ahmed Raza');
    expect(find.text('Teacher Detail'), findsOneWidget);
    expect(find.text('Personal Information'), findsOneWidget);
    expect(find.text('Teacher Site Authentication Detail'), findsOneWidget);
    // No GoRouter "Page Not Found" fallback.
    expect(find.textContaining('no routes for location'), findsNothing);
  });
}
