// Smoke test for the Examination screens: pumps each page in a themed
// ProviderScope (mock repos are the default wiring) and confirms it builds past
// loading and renders real seeded content — catching runtime wiring errors that
// analyze cannot.

import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/exams/presentation/pages/exam_list_page.dart';
import 'package:edumanage/features/exams/presentation/pages/marks_entry_page.dart';
import 'package:edumanage/features/exams/presentation/pages/promotion_page.dart';
import 'package:edumanage/features/exams/presentation/pages/report_card_page.dart';
import 'package:edumanage/features/exams/presentation/pages/results_page.dart';
import 'package:edumanage/features/exams/presentation/pages/student_marks_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpPage(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1200, 2000);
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

  testWidgets('Junior Examination lists seeded exams', (tester) async {
    await pumpPage(
      tester,
      const ExamListPage(curriculumType: CurriculumType.junior),
    );
    expect(find.text('Junior Examination'), findsOneWidget);
    expect(find.text('Grade 6 - A'), findsWidgets); // a junior class exam
  });

  testWidgets('Board Examination lists the SSC classes', (tester) async {
    await pumpPage(
      tester,
      const ExamListPage(curriculumType: CurriculumType.board),
    );
    expect(find.text('Board Examination'), findsOneWidget);
    expect(find.text('SSC - IX'), findsWidgets);
  });

  testWidgets('Marks Entry renders its selectors', (tester) async {
    await pumpPage(
      tester,
      const MarksEntryPage(curriculumType: CurriculumType.junior),
    );
    expect(find.text('Marks Entry'), findsOneWidget);
    expect(find.text('Pick an exam and subject'), findsOneWidget);
  });

  testWidgets('Results page renders its exam selector', (tester) async {
    await pumpPage(
      tester,
      const ResultsPage(curriculumType: CurriculumType.junior),
    );
    expect(find.text('Junior Results'), findsOneWidget);
    expect(
      find.text('Choose an exam to see its class result sheet.'),
      findsOneWidget,
    );
  });

  testWidgets('Report Card (admin) renders pickers', (tester) async {
    await pumpPage(tester, const ReportCardPage());
    expect(find.text('Report Card'), findsOneWidget);
    expect(find.text('Pick an exam and student'), findsOneWidget);
  });

  testWidgets('Promotion renders its selector', (tester) async {
    await pumpPage(tester, const PromotionPage());
    expect(find.text('Promotion'), findsOneWidget);
    expect(find.text('Select an exam'), findsOneWidget);
  });

  testWidgets('Student Marks & Grades renders the demo student\'s result',
      (tester) async {
    // std-02 (Fatima Noor, Grade 6 - A) has seeded mid-term marks.
    await pumpPage(tester, const StudentMarksPage(studentId: 'std-02'));
    expect(find.text('Marks & Grades'), findsOneWidget);
    expect(find.text('Mid Term Examination · Term 1'), findsOneWidget);
  });

  testWidgets('Student Report Card renders the demo student\'s card',
      (tester) async {
    await pumpPage(tester, const ReportCardPage(studentId: 'std-02'));
    expect(find.text('Report Card'), findsOneWidget);
    expect(find.text('Fatima Noor'), findsWidgets);
  });
}
