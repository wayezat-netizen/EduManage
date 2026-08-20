// Router-level test for the Examination module. Drives the REAL app + GoRouter:
// admin logs in, opens the Junior curriculum section, and navigates to its
// Examination / Marks Entry / Results screens plus the shared Report Card and
// Promotion leaves — asserting each resolves to its real page, never the
// FeaturePlaceholder. This is the coverage the page-level smoke tests bypass.

import 'package:edumanage/app/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:edumanage/features/exams/presentation/pages/class_performance_page.dart';

import '../support/hive_test_env.dart';

void _drain(WidgetTester tester) {
  while (true) {
    final ex = tester.takeException();
    if (ex == null) break;
    if (ex.toString().toLowerCase().contains('overflow')) continue;
    throw ex;
  }
}

Future<void> _tap(WidgetTester tester, String label) async {
  // Scoped to the sidebar: the dashboard's Easy My Performance card offers the
  // same curriculum names ('Junior', 'Middle', …) in its Section picker, so an
  // unscoped find.text would open that dropdown instead of the nav section.
  final finder = find.descendant(
    of: find.byKey(const Key('app-sidebar')),
    matching: find.text(label),
  );
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
  _drain(tester);
}

const _placeholder = 'This module is scaffolded and ready to build.';

void main() {
  // The app boots its Hive-backed repositories, so the boxes must be open.
  useHiveTestBoxesOnce();

  _reportRouteTest();

  testWidgets('Admin: the Junior exam section + Report Card/Promotion open real pages',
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

    // Expand the Junior curriculum section, then open each screen.
    await _tap(tester, 'Junior');

    await _tap(tester, 'Examination');
    expect(find.text('Junior Examination'), findsOneWidget);
    expect(find.text(_placeholder), findsNothing);

    await _tap(tester, 'Marks Entry');
    expect(find.text('Enter marks for Junior exams.'), findsOneWidget);

    await _tap(tester, 'Results');
    expect(find.text('Junior Results'), findsOneWidget);

    // Shared cross-curriculum leaves.
    await _tap(tester, 'Report Card');
    expect(find.text('Generate a student’s term report card.'), findsOneWidget);

    await _tap(tester, 'Promotion');
    expect(
      find.text('Promote a class to the next grade after its final exam.'),
      findsOneWidget,
    );
    expect(find.text(_placeholder), findsNothing);
  });
}

// Ayesha's dashboard shortcut: '/admin/<curriculum>-performance-report' with a
// class and term in the query skips the picker screen and opens the sheet
// itself. That branch is what "Get Result" hits in the real app, so drive the
// real router at it and assert it resolves to the report, not the pickers.
void _reportRouteTest() {
  testWidgets('Admin: a performance-report URL with class+term opens the sheet',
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
    _drain(tester);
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

    final ctx = tester.element(find.text('Admin Portal'));
    GoRouter.of(ctx).go(
      '/admin/junior-performance-report?class=c1&term=t1&month=term',
    );
    await tester.pumpAndSettle();
    _drain(tester);

    expect(find.byType(ClassPerformanceReportPage), findsOneWidget);
    expect(find.byType(ClassPerformancePage), findsNothing);

    // Without a selection the same route still shows the pickers.
    GoRouter.of(tester.element(find.byType(ClassPerformanceReportPage)))
        .go('/admin/junior-performance-report');
    await tester.pumpAndSettle();
    _drain(tester);
    expect(find.byType(ClassPerformancePage), findsOneWidget);
    expect(find.byType(ClassPerformanceReportPage), findsNothing);
  });
}
