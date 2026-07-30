// Smoke tests for all four role dashboards — each must render its real KPI
// cards (derived from the shared seeds) with no runtime wiring errors.

import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/dashboard/presentation/controllers/dashboard_providers.dart';
import 'package:edumanage/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:edumanage/features/finance/presentation/pages/finance_dashboard_page.dart';
import 'package:edumanage/features/student/presentation/pages/student_dashboard_page.dart';
import 'package:edumanage/features/students/domain/entities/registration.dart';
import 'package:edumanage/features/students/domain/entities/student.dart';
import 'package:edumanage/features/students/presentation/controllers/student_providers.dart';
import 'package:edumanage/features/teacher/presentation/pages/teacher_dashboard_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Three real Recent-Admissions rows so the overflow tests measure the card
  // at its true (data) height, not the shorter empty-state placeholder.
  final sampleAdmissions = <Registration>[
    for (var i = 0; i < 3; i++)
      Registration(
        id: '$i',
        schoolId: 's',
        bFormCnic: '00000-0000000-$i',
        firstName: 'Applicant',
        lastName: '$i',
        className: 'Class ${i + 1}',
        status: 'pending',
        createdDate: DateTime(2026, 7, 10 + i),
      ),
  ];
  final adminOverrides = [
    recentAdmissionsProvider.overrideWithValue(
      AsyncValue.data(sampleAdmissions),
    ),
  ];
  Future<void> pump(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1300, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppThemes.themeFor(AppThemeId.cleanBlue),
          home: Scaffold(body: page),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Admin dashboard renders school-wide KPIs', (tester) async {
    await pump(tester, const DashboardPage());
    expect(find.text('Total Students'), findsOneWidget);
    expect(find.text('Teaching & Staff'), findsOneWidget);
    expect(find.text('Fees Collected (July)'), findsOneWidget);
    expect(find.text('Attendance Today'), findsOneWidget);
    expect(find.text('Fee Collection'), findsOneWidget);
    expect(find.text('Fee Status'), findsOneWidget);
    expect(find.text('Recent Admissions'), findsOneWidget);
    // The dashboard ends after Recent Admissions + the rail's schedule — the
    // Transport hero and Campus Directory cards were removed in the redesign.
    expect(find.text("Today's Schedule"), findsOneWidget);
  });

  // The bold admin dashboard must fit one screen without scrolling at 100%
  // zoom. Pump it at common desktop content sizes and assert the layout raises
  // no RenderFlex overflow. (Sizes are logical px = the window minus typical
  // OS/app chrome, so this approximates the real viewport the shell gets.)
  for (final size in const [
    Size(2560, 1440), // large desktop → fixed one-screen path
    Size(1920, 1080), // 1080p → fixed one-screen path
    Size(1920, 940), // typical maximized web window → fixed one-screen path
    Size(1366, 768), // short laptop → graceful scroll fallback
    Size(1280, 800), // short laptop → graceful scroll fallback
  ]) {
    testWidgets('Admin dashboard does not overflow at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: adminOverrides,
          child: MaterialApp(
            theme: AppThemes.themeFor(AppThemeId.cleanBlue),
            home: const Scaffold(body: DashboardPage()),
          ),
        ),
      );
      // Explicit pumps (not pumpAndSettle) — the subjects FutureProvider's
      // 300ms delay would otherwise trip pumpAndSettle's pending-timer check;
      // layout (and any overflow) is exercised on these pumps regardless.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        tester.takeException(),
        isNull,
        reason: 'Dashboard overflowed / errored at $size',
      );
    });
  }

  // At a typical maximized-window height the bold admin front page must be
  // fixed on one screen: no *page* scroll, and the main column (KPIs, charts,
  // Recent Admissions) laid out whole. The right rail is the one exception —
  // it now carries five cards (calendar, attendance, remarks, top students,
  // agenda), far more than one screen's worth, so it scrolls inside its own
  // fixed slot rather than overflowing. Exactly one scroll view is expected,
  // and it must be the rail's.
  testWidgets('Admin dashboard lays out fixed — nothing scrolls at 1920x940', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1920, 940);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: adminOverrides,
        child: MaterialApp(
          theme: AppThemes.themeFor(AppThemeId.cleanBlue),
          home: const Scaffold(body: DashboardPage()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // The rail now holds just the calendar + the agenda (which stretches into
    // the leftover height), so it fits without a scroll view of its own —
    // and the page itself must still never scroll.
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(find.text("Today's Schedule"), findsOneWidget);
    expect(find.text('Recent Admissions'), findsOneWidget);
  });

  testWidgets('Teacher dashboard renders class KPIs', (tester) async {
    tester.view.physicalSize = const Size(1300, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          studentsProvider.overrideWith((ref) => <Student>[]),
        ],
        child: MaterialApp(
          theme: AppThemes.themeFor(AppThemeId.cleanBlue),
          home: const Scaffold(body: TeacherDashboardPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Submitted Tests'), findsOneWidget);
    expect(find.text('Pending Marks'), findsOneWidget);
  });

  testWidgets('Student dashboard renders personal KPIs', (tester) async {
    await pump(tester, const StudentDashboardPage());
    expect(find.text('My Attendance'), findsOneWidget);
    expect(find.text('Fees Due'), findsOneWidget);
  });

  testWidgets('Finance dashboard renders fee KPIs', (tester) async {
    await pump(tester, const FinanceDashboardPage());
    expect(find.text('Finance Overview'), findsOneWidget);
  });
}