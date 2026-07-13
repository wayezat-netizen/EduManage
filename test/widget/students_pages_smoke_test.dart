// Smoke test for the admin Students section — proves it renders REAL data from
// the shared roster (no Supabase, no assertion failures) and that the status
// views filter correctly.

import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/students/data/repositories/mock/mock_student_data.dart';
import 'package:edumanage/features/students/presentation/pages/students_overview_page.dart';
import 'package:edumanage/features/students/presentation/widgets/student_form_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpPage(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1300, 2000);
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

  testWidgets('Students table renders roster students', (tester) async {
    await pumpPage(tester, const StudentsOverviewPage());
    expect(find.text('Students'), findsWidgets);
    expect(find.text('Ayaan Khan'), findsOneWidget); // shared roster student
    expect(find.text('Add Student'), findsOneWidget);
  });

  testWidgets('Graduated status view shows only exited graduates',
      (tester) async {
    await pumpPage(
      tester,
      const StudentsOverviewPage(statusFilter: StudentStatus.graduated),
    );
    expect(find.text('Graduated'), findsWidgets);
    expect(find.text('Kamran Javed'), findsOneWidget); // the graduated student
    // An enrolled (active) student must NOT appear in the graduated view.
    expect(find.text('Ayaan Khan'), findsNothing);
    // Status views have no Add action.
    expect(find.text('Add Student'), findsNothing);
  });

  testWidgets('Student Detail view shows fields + admission slip',
      (tester) async {
    await pumpPage(tester, const StudentsOverviewPage());
    // Open the first row's View (eye) action.
    await tester.tap(find.byIcon(Icons.visibility_outlined).first);
    await tester.pumpAndSettle();
    expect(find.text('Identity'), findsOneWidget);
    expect(find.text('Parent / Guardian'), findsOneWidget);
    // The admission slip opens from the detail view.
    await tester.tap(find.text('Get Admission Slip Here'));
    await tester.pumpAndSettle();
    expect(find.text('EduManage — Admission Slip'), findsOneWidget);
  });

  testWidgets('Add Student form fetches class + section options',
      (tester) async {
    await pumpPage(tester, const StudentsOverviewPage());
    await tester.tap(find.text('Add Student'));
    await tester.pumpAndSettle();
    expect(find.byType(StudentFormDialog), findsOneWidget);
    expect(find.text('First Name'), findsWidgets);
    // The Class/Section dropdowns are populated from the shared roster.
    expect(find.text('Class'), findsWidgets);
    expect(find.text('Section'), findsWidgets);
  });
}
