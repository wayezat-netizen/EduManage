// Smoke tests for all four role dashboards — each must render its real KPI
// cards (derived from the shared seeds) with no runtime wiring errors.

import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:edumanage/features/finance/presentation/pages/finance_dashboard_page.dart';
import 'package:edumanage/features/student/presentation/pages/student_dashboard_page.dart';
import 'package:edumanage/features/teacher/presentation/pages/teacher_dashboard_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
    expect(find.text('Total Staff'), findsOneWidget);
    expect(find.text('Fees Collected'), findsOneWidget);
    expect(find.text('Attendance Today'), findsOneWidget);
    expect(find.text('Fee Collection'), findsOneWidget);
    expect(find.text('Fee Status'), findsOneWidget);
    expect(find.text('Recent Admissions'), findsOneWidget);
    // The Activity feed was replaced by the right-rail schedule + Transport
    // feature card when the admin front page moved to the bold mockup layout.
    expect(find.text("Today's Schedule"), findsOneWidget);
    expect(find.text('Transport — live monitoring'), findsOneWidget);
  });

  testWidgets('Teacher dashboard renders class KPIs', (tester) async {
    await pump(tester, const TeacherDashboardPage());
    expect(find.text('My Classes'), findsWidgets);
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
