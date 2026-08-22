// Smoke tests for all four role dashboards — each must render its real KPI
// cards (derived from the shared seeds) with no runtime wiring errors.

import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/dashboard/presentation/controllers/dashboard_providers.dart';
import 'package:edumanage/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:edumanage/features/dashboard/presentation/widgets/performance_quick_card.dart';
import 'package:edumanage/features/finance/presentation/pages/finance_dashboard_page.dart';
import 'package:edumanage/features/student/presentation/pages/student_dashboard_page.dart';
import 'package:edumanage/features/students/domain/entities/registration.dart';
import 'package:edumanage/features/students/domain/entities/student.dart';
import 'package:edumanage/features/students/presentation/controllers/student_providers.dart';
import 'package:edumanage/features/teacher/presentation/pages/teacher_dashboard_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

void main() {
  // Repositories under these pages are Hive-backed; open the boxes.
  useHiveTestBoxesOnce();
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
    // Bounded pumps, not `pumpAndSettle`: the admin dashboard's donut keeps a
    // slow ambient sheen running by design, so the frame queue never empties.
    // Long enough here for the 1.9s entry sweep to finish, so no assertion can
    // land on a half-drawn frame.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2200));
  }

  testWidgets('Admin dashboard renders school-wide KPIs', (tester) async {
    await pump(tester, const DashboardPage());
    expect(find.text('Total Students'), findsOneWidget);
    expect(find.text('Teaching & Staff'), findsOneWidget);
    // The month is the series' last point, not a literal — the tile used to say
    // "July" forever.
    expect(find.textContaining('Fees Collected'), findsOneWidget);
    expect(find.text('Attendance Today'), findsOneWidget);
    expect(find.text('Fee Collection Activity'), findsOneWidget);
    expect(find.text('Fee Status'), findsOneWidget);
    // The dashboard ends after the charts + the rail's agenda. Recent
    // Admissions was later pulled out of the rail so the agenda could take the
    // whole leftover height — the fixed-layout tests below assert it stays out,
    // so this test must not expect it back.
    expect(find.text('Recent Admissions'), findsNothing);
    // The rail's agenda was replaced by the Easy My Performance lookup.
    expect(find.text("Today's Schedule"), findsNothing);
    expect(find.text('Easy My Performance'), findsOneWidget);
    expect(find.text('Get Result'), findsOneWidget);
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

  // The bold admin front page is specified to never scroll on a desktop-width
  // window, at ANY height — the height gate that used to drop it into a
  // scrolling fallback is gone. Both a tall and a short window are checked,
  // and neither may overflow either: the schedule card drops the agenda rows
  // that don't fit rather than running past the bottom. The short case is the
  // one that regressed silently when ScheduleCard's row-height constant was
  // derived instead of measured.
  for (final size in const [Size(1920, 940), Size(1366, 768), Size(1280, 620)]) {
    testWidgets(
      'Admin dashboard lays out fixed — nothing scrolls at '
      '${size.width ~/ 1}x${size.height ~/ 1}',
      (tester) async {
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
        await tester.pump();
        // Long enough for the donut's 900ms entry sweep to finish, so a
        // mid-animation frame can't hide a layout problem.
        await tester.pump(const Duration(milliseconds: 1200));

        expect(tester.takeException(), isNull, reason: 'overflowed at $size');
        // The page itself must never scroll. The only scroll view allowed
        // anywhere on it is inside the performance lookup, which scrolls its
        // own pickers rather than overflow the rail on a short window.
        expect(
          find.byType(SingleChildScrollView).evaluate().length,
          find
              .descendant(
                of: find.byType(PerformanceQuickCard),
                matching: find.byType(SingleChildScrollView),
              )
              .evaluate()
              .length,
          reason: 'something outside the performance card scrolls at $size',
        );
        expect(find.text('Easy My Performance'), findsOneWidget);
        // Recent Admissions was removed from the rail so the agenda could take
        // the whole leftover height; asserted absent so it doesn't drift back.
        expect(find.text('Recent Admissions'), findsNothing);
      },
    );
  }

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
