// Router-level test for the admin Students section. Drives the REAL app +
// GoRouter (admin login → sidebar) and confirms the Students pages render REAL
// roster data instead of throwing — the module used to be Supabase-only and
// asserted/errored offline. Also checks a status view (Graduated) filters to
// the exited students.

import 'package:edumanage/app/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/hive_test_env.dart';

void _drain(WidgetTester tester) {
  while (true) {
    final ex = tester.takeException();
    if (ex == null) break;
    if (ex.toString().toLowerCase().contains('overflow')) continue;
    throw ex;
  }
}

Future<void> _tap(WidgetTester tester, String label, {int index = 0}) async {
  final finder = find.text(label);
  await tester.ensureVisible(finder.at(index));
  await tester.pumpAndSettle();
  await tester.tap(finder.at(index));
  await tester.pumpAndSettle();
  _drain(tester);
}


void main() {
  // Repositories under these pages are Hive-backed; open the boxes.
  useHiveTestBoxesOnce();
  testWidgets('Admin Students section renders roster data (no assertion errors)',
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
    expect(find.text('Admin Portal'), findsOneWidget);

    // Expand the Students section (header is the first 'Students' match).
    await _tap(tester, 'Students');

    // Open the main Students screen. Its nav leaf is 'Student By
    // Sections/Classes' — the landing is a class picker, so the roster appears
    // once a class is chosen rather than as one flat table.
    await _tap(tester, 'Student By Sections/Classes');
    expect(find.text('Student By Sections/Classes'), findsWidgets);
    expect(find.textContaining('Girls Campus'), findsWidgets);
    expect(
      find.text('This module is scaffolded and ready to build.'),
      findsNothing,
    );

    // The Graduated status view filters to the exited students.
    await _tap(tester, 'Graduated');
    expect(find.text('Kamran Javed'), findsOneWidget);
    expect(find.text('Ayaan Khan'), findsNothing);

    // Admission queue renders the seeded pending applicants (real page, not a
    // FeaturePlaceholder).
    await _tap(tester, 'Admission');
    expect(find.text('Bilal Ahmed'), findsOneWidget);
    expect(
      find.text('This module is scaffolded and ready to build.'),
      findsNothing,
    );

    // Registration (stage-1) form renders its required fields.
    await _tap(tester, 'Registration');
    expect(find.text('B-Form / CNIC No'), findsWidgets);
  });
}
