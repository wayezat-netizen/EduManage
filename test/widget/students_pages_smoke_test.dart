// Smoke test for the admin Students section — proves it renders REAL data from
// the shared roster (no Supabase, no assertion failures) and that the status
// views filter correctly.

import 'package:edumanage/core/config/school_identity.dart';
import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/finance/data/repositories/mock/mock_finance_data.dart'
    show rosterStudentName;
import 'package:edumanage/features/students/data/repositories/mock/mock_student_data.dart';
import 'package:edumanage/features/students/presentation/pages/students_overview_page.dart';
import 'package:edumanage/features/students/presentation/widgets/student_form_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

void main() {
  // Repositories under these pages are Hive-backed; open the boxes.
  useHiveTestBoxesOnce();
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

  testWidgets('Students landing lists the campus class groups', (tester) async {
    await pumpPage(tester, const StudentsOverviewPage());
    // The landing is a class picker, not a flat table: pick a class (or search)
    // to see students. Drilling in is covered by the next test.
    expect(find.text('Student By Sections/Classes'), findsOneWidget);
    expect(find.textContaining('Girls Campus'), findsWidgets);
    expect(find.text('Add Student'), findsOneWidget);
  });

  // Asserting the roster's own spelling rather than a hardcoded name — the
  // seed names have been re-generated before, which silently broke this test.
  final rosterStudent = rosterStudentName('std-01', '');

  testWidgets('Students: global search finds a roster student', (tester) async {
    await pumpPage(tester, const StudentsOverviewPage());
    await tester.enterText(
      find.byType(TextField).first,
      rosterStudent.split(' ').first,
    );
    await tester.pump(const Duration(milliseconds: 400)); // debounce
    await tester.pumpAndSettle();
    expect(find.text('Search Results'), findsOneWidget);
    expect(find.text(rosterStudent), findsWidgets);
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
    expect(find.text(rosterStudent), findsNothing);
    // Status views have no Add action.
    expect(find.text('Add Student'), findsNothing);
  });

  testWidgets('Student Detail view shows fields + admission slip',
      (tester) async {
    await pumpPage(tester, const StudentsOverviewPage());
    // The landing is a class picker, so search first to get a student row, then
    // open its View (eye) action — the journey a user actually takes.
    await tester.enterText(find.byType(TextField).first, 'Ayaan');
    await tester.pump(const Duration(milliseconds: 400)); // search debounce
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.visibility_outlined).first);
    await tester.pumpAndSettle();
    expect(find.text('Identity'), findsOneWidget);
    expect(find.text('Parent / Guardian'), findsOneWidget);
    // The admission slip opens from the detail view.
    await tester.tap(find.text('Get Admission Slip Here'));
    await tester.pumpAndSettle();
    // Titled from the school's own identity, not a hardcoded product name.
    expect(
      find.text('${SchoolIdentity.shortName} — Admission Slip'),
      findsOneWidget,
    );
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
