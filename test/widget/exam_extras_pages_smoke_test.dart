// Smoke tests for the new curriculum-specific Examination pages (audit
// §B.3/§B.8) — proves each renders real data/forms rather than throwing or
// falling through to a placeholder.

import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/exams/presentation/pages/academic_calendar_pages.dart';
import 'package:edumanage/features/exams/presentation/pages/board_pages.dart';
import 'package:edumanage/features/exams/presentation/pages/cambridge_pages.dart';
import 'package:edumanage/features/exams/presentation/pages/junior_pages.dart';
import 'package:edumanage/features/exams/presentation/pages/middle_pages.dart';
import 'package:edumanage/features/exams/presentation/pages/shared_exam_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

void main() {
  // Repositories under these pages are Hive-backed; open the boxes.
  useHiveTestBoxesOnce();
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

  testWidgets('Academic Year page renders the seeded year', (tester) async {
    await pump(tester, const AcademicYearPage());
    expect(find.text('Academic Year'), findsWidgets);
    expect(find.text('2025–2026'), findsOneWidget);
  });

  testWidgets('Terms page renders seeded terms', (tester) async {
    await pump(tester, const TermsPage());
    // Seeded term names are 'First Term (Mid Term 2026-27)' etc.
    expect(find.textContaining('Term'), findsWidgets);
  });

  testWidgets('Board Groups page offers the create action on an empty school',
      (tester) async {
    // The repository no longer ships three invented groups ("Pre-Medical A"…),
    // so a school that has defined none sees the empty state and the way to
    // create one — not somebody else's streams.
    await pump(tester, const BoardGroupsPage());
    expect(find.text('Pre-Medical A'), findsNothing);
    expect(find.text('Add Board Group'), findsOneWidget);
  });

  testWidgets('Board Subjects (shared catalog) renders subjects',
      (tester) async {
    await pump(
      tester,
      const SubjectCatalogPage(curriculumType: CurriculumType.board),
    );
    expect(find.text('Physics'), findsWidgets);
  });

  testWidgets('Student Registry page renders', (tester) async {
    await pump(tester, const StudentRegistryPage());
    expect(find.text('Register Student'), findsOneWidget);
  });

  testWidgets('Cambridge Add Students page renders', (tester) async {
    await pump(tester, const CambridgeAddStudentsPage());
    expect(find.text('Enrol Student'), findsOneWidget);
  });

  testWidgets('Junior Point System shows the catalog', (tester) async {
    await pump(tester, const PointSystemPage());
    expect(find.text('Homework Done'), findsOneWidget);
  });

  testWidgets(
    'Middle, Board and Cambridge load the Junior enrichment tools',
    (tester) async {
      for (final curriculum in const [
        CurriculumType.middle,
        CurriculumType.board,
        CurriculumType.cambridge,
      ]) {
        await pump(tester, PointSystemPage(curriculumType: curriculum));
        expect(find.text('Point System'), findsOneWidget);

        await pump(tester, AddPointPage(curriculumType: curriculum));
        expect(find.text('Add Point'), findsOneWidget);

        await pump(
          tester,
          MyPerformanceDurationPage(curriculumType: curriculum),
        );
        expect(find.text('My Performance Duration'), findsOneWidget);

        await pump(tester, ExtraClassesPage(curriculumType: curriculum));
        expect(find.text('Extra Classes'), findsOneWidget);

        await pump(tester, SyllabusPage(curriculumType: curriculum));
        expect(find.text('Syllabus'), findsOneWidget);
      }
    },
  );

  testWidgets('Middle Success Table renders', (tester) async {
    await pump(tester, const ClassSuccessTablePage());
    expect(find.text('Classes Success Table'), findsWidgets);
  });

  testWidgets('Annual Results page renders for a curriculum', (tester) async {
    await pump(
      tester,
      const AnnualResultsPage(curriculumType: CurriculumType.junior),
    );
    expect(find.textContaining('Annual Result'), findsWidgets);
  });
}
