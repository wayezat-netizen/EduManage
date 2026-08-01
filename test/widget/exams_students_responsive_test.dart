// Renders every Academics (Examination) and Students screen at a phone width
// and at a desktop width and asserts nothing overflowed or threw.
//
// Same standing recipe as `finance_responsive_test.dart` — a phone-width render
// catches overflows a desktop render never shows. These two modules were just
// moved onto the shared table-cell kit, which changed the natural width of most
// columns (a NameCell carries a 32px glyph and a second line; a RowActions
// column replaced rows of labelled buttons), so their layouts need the same
// guard Finance already has.
//
// It asserts on rendering only, never on seeded content: the repositories are
// empty or seed-backed under test, and each page's empty/loading state is
// exactly the state a layout is most likely to get wrong.

import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/exams/presentation/pages/academic_calendar_pages.dart';
import 'package:edumanage/features/exams/presentation/pages/board_pages.dart';
import 'package:edumanage/features/exams/presentation/pages/cambridge_pages.dart';
import 'package:edumanage/features/exams/presentation/pages/exam_list_page.dart';
import 'package:edumanage/features/exams/presentation/pages/junior_pages.dart';
import 'package:edumanage/features/exams/presentation/pages/middle_pages.dart';
import 'package:edumanage/features/exams/presentation/pages/promotion_page.dart';
import 'package:edumanage/features/exams/presentation/pages/results_page.dart';
import 'package:edumanage/features/exams/presentation/pages/shared_exam_pages.dart';
import 'package:edumanage/features/students/presentation/pages/add_fee_plan_page.dart';
import 'package:edumanage/features/students/presentation/pages/admission_queue_page.dart';
import 'package:edumanage/features/students/presentation/pages/graduated_students_page.dart';
import 'package:edumanage/features/students/presentation/pages/old_student_registration_page.dart';
import 'package:edumanage/features/students/presentation/pages/students_overview_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

void main() {
  // Repositories under these pages are Hive-backed; open the boxes.
  useHiveTestBoxesOnce();
  Future<void> pumpAt(WidgetTester tester, Widget page, Size size) async {
    tester.view.physicalSize = size;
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
    expect(tester.takeException(), isNull);
  }

  // Narrow enough to force every stacked/wrapping branch; wide enough to force
  // the side-by-side ones.
  const phone = Size(420, 900);
  const desktop = Size(1400, 1000);

  final pages = <String, Widget Function()>{
    // Academics — one page per distinct table/form shape in the module.
    'Junior examination': () =>
        const ExamListPage(curriculumType: CurriculumType.junior),
    'Junior point system': () => const PointSystemPage(),
    'Junior add point': () => const AddPointPage(),
    'Junior performance duration': () => const MyPerformanceDurationPage(),
    'Junior extra classes': () => const ExtraClassesPage(),
    'Junior syllabus': () => const SyllabusPage(),
    'Middle class success table': () => const ClassSuccessTablePage(),
    'Middle fail students': () => const FailStudentsPage(),
    'Board groups': () => const BoardGroupsPage(),
    'Add board exam': () => const AddBoardExamPage(),
    'Board student registry': () => const StudentRegistryPage(),
    'Start Cambridge exam': () => const StartCambridgeExamPage(),
    'Cambridge add students': () => const CambridgeAddStudentsPage(),
    'Subject catalog': () =>
        const SubjectCatalogPage(curriculumType: CurriculumType.board),
    'Annual results': () =>
        const AnnualResultsPage(curriculumType: CurriculumType.junior),
    'Results': () => const ResultsPage(curriculumType: CurriculumType.junior),
    'Promotion': () => const PromotionPage(),
    'Academic year': () => const AcademicYearPage(),
    'Terms': () => const TermsPage(),
    // Students — the four pages just moved onto the shared cells, plus the
    // module's reference list page.
    'Students': () => const StudentsOverviewPage(),
    'Admission queue': () => const AdmissionQueuePage(),
    'Graduated students': () => const GraduatedStudentsPage(),
    'Old student registration': () => const OldStudentRegistrationPage(),
    'Add fee plan': () => const AddFeePlanPage(),
  };

  for (final entry in pages.entries) {
    testWidgets('${entry.key} renders at phone width', (tester) async {
      await pumpAt(tester, entry.value(), phone);
    });

    testWidgets('${entry.key} renders at desktop width', (tester) async {
      await pumpAt(tester, entry.value(), desktop);
    });
  }
}
