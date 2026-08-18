// Smoke test for the Examination screens: pumps each page in a themed
// ProviderScope (mock repos are the default wiring) and confirms it builds past
// loading and renders real seeded content — catching runtime wiring errors that
// analyze cannot.

import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import 'package:edumanage/features/class_performance/presentation/pages/class_performance_page.dart';
import 'package:edumanage/features/exams/data/repositories/mock/mock_exam_data.dart';
import 'package:edumanage/features/exams/presentation/pages/exam_list_page.dart';
import 'package:edumanage/features/exams/presentation/pages/marks_entry_page.dart';
import 'package:edumanage/features/exams/presentation/pages/promotion_page.dart';
import 'package:edumanage/features/exams/presentation/pages/report_card_page.dart';
import 'package:edumanage/features/exams/presentation/pages/results_page.dart';
import 'package:edumanage/features/exams/presentation/pages/student_marks_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

/// True when at least one class of [curriculum] is visible on screen. The exam
/// tables are paginated and sorted, so naming a single expected class couples
/// the test to both the roster's spelling and the current sort order.
bool _anyClassListed(String curriculum) => roster.seedClasses
    .where((c) => c.curriculumType == curriculum)
    .any((c) => find.text(c.name).evaluate().isNotEmpty);

void main() {
  // Repositories under these pages are Hive-backed; open the boxes.
  useHiveTestBoxesOnce();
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
    // Class names come from the shared roster, and the table is paginated and
    // sorted — so assert that SOME junior class is listed rather than naming
    // one, which would depend on both the current names and the sort order.
    expect(_anyClassListed(CurriculumType.junior), isTrue);
  });

  testWidgets('Board Examination lists the SSC classes', (tester) async {
    await pumpPage(
      tester,
      const ExamListPage(curriculumType: CurriculumType.board),
    );
    expect(find.text('Board Examination'), findsOneWidget);
    expect(_anyClassListed(CurriculumType.board), isTrue);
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

  for (final size in [
    const Size(320, 800),
    const Size(768, 1024),
    const Size(1440, 900),
  ]) {
    testWidgets(
      'Report Card, Promotion and Class Performance do not overflow at $size',
      (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppThemes.themeFor(AppThemeId.cleanBlue),
            home: const Scaffold(body: ReportCardPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppThemes.themeFor(AppThemeId.cleanBlue),
            home: const Scaffold(body: PromotionPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppThemes.themeFor(AppThemeId.cleanBlue),
              home: const Scaffold(body: ClassPerformancePage()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Student Marks & Grades renders the demo student\'s result',
      (tester) async {
    // std-02 (Fatima Noor) has seeded mid-term marks.
    await pumpPage(tester, const StudentMarksPage(studentId: 'std-02'));
    expect(find.text('Marks & Grades'), findsOneWidget);
    // The page renders '<exam name> · <term name>'; both come from the seed, so
    // read them from it rather than hardcoding a term that gets renamed.
    final midTerm = seedExams().firstWhere((e) => e.name.contains('Mid Term'));
    expect(
      find.text('${midTerm.name} · ${midTerm.termName}'),
      findsWidgets,
    );
  });

  testWidgets('Student Report Card renders the demo student\'s card',
      (tester) async {
    await pumpPage(tester, const ReportCardPage(studentId: 'std-02'));
    expect(find.text('Report Card'), findsOneWidget);
    expect(find.text('Fatima Noor'), findsWidgets);
  });
}
