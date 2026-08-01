// Renders every Management screen (School Setup · Staff · Administrator ·
// Students) at a phone width and at a desktop width and asserts nothing
// overflowed or threw.
//
// Same standing recipe as `finance_responsive_test.dart` and
// `exams_students_responsive_test.dart`. These modules were just moved onto the
// shared toolbar/table primitives — `AppToolbar(compact:)` collapses its
// cluster below 620px and `AppDataTable` swaps its grid for stacked cards below
// 720px — so a phone-width render is the only thing that exercises those
// branches at all.
//
// It asserts on rendering only, never on seeded content: each page's
// empty/loading state is exactly the state a layout is most likely to get
// wrong.

import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/school_setup/presentation/pages/classes_page.dart';
import 'package:edumanage/features/school_setup/presentation/pages/sections_page.dart';
import 'package:edumanage/features/school_setup/presentation/pages/terms_page.dart';
import 'package:edumanage/features/students/presentation/pages/class_roster_page.dart';
import 'package:edumanage/features/students/presentation/pages/student_detail_page.dart';
import 'package:edumanage/features/students/presentation/pages/students_overview_page.dart';
import 'package:edumanage/features/students/domain/entities/student.dart';
import 'package:edumanage/features/teachers/presentation/pages/staff_extra_pages.dart';
import 'package:edumanage/features/teachers/presentation/pages/staff_list_page.dart';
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
    // Bounded pumps, not `pumpAndSettle`: a page that stays in its loading
    // state shows a `TableSkeleton`, whose pulse runs indefinitely by design,
    // so there is no "settled" frame to wait for. Under test the Hive-backed
    // repositories never resolve, which is exactly the state this guard needs
    // to cover — and an overflow throws during layout, so it is caught by the
    // pumps we do run.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  }

  // Narrow enough to force every stacked/wrapping branch (and the table's
  // compact card mode); wide enough to force the side-by-side ones.
  const phone = Size(420, 900);
  const desktop = Size(1400, 1000);

  const sampleStudent = Student(
    id: 's-test-1',
    fullName: 'Test Student',
    status: 'active',
    rollNumber: '12',
    className: 'Class 6',
    sectionName: 'Girls',
    fatherName: 'Test Father',
  );

  final pages = <String, Widget Function()>{
    // School Setup — the three list pages that share the compact toolbar.
    'Sections': () => const SectionsPage(),
    'Classes': () => const ClassesPage(),
    'Terms': () => const TermsPage(),
    // Staff — one page per distinct list shape, plus the detail-style pages.
    'Staff dashboard': () => const StaffDashboardPage(),
    'Teachers': () => const StaffListPage(view: StaffView.teaching),
    'Staff non-teaching': () =>
        const StaffListPage(view: StaffView.nonTeaching),
    'Staff vacated': () => const StaffListPage(view: StaffView.vacated),
    'Staff transferred in': () => const StaffTransfersPage(inbound: true),
    'Staff transferred out': () => const StaffTransfersPage(inbound: false),
    // Administrator.
    'Administrator': () => const AdministratorPage(),
    // Students.
    'Students overview': () => const StudentsOverviewPage(),
    'Students graduated view': () =>
        const StudentsOverviewPage(statusFilter: 'graduated'),
    'Class roster': () =>
        const ClassRosterPage(classId: 'g-class-6', className: 'Class 6'),
    'Student detail': () => const StudentDetailView(student: sampleStudent),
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
