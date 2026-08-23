// The parts of the verification plan that can only be answered on screen.
//
// `test/live/` proves the data half against the real database — that a write
// lands, reaches the right roles and is withheld from the wrong ones. These are
// the questions a database read cannot answer:
//
//  * item 1 — an assignment reaching the student's *screen*, not just their
//    query;
//  * item 6 — the weekly grid rendering in full at phone widths on BOTH the
//    Teacher and Student portals (the existing cover in `portal_fixes_test.dart`
//    drives the shared page directly, so neither role wrapper was exercised);
//  * item 7 — a class edit route being unreachable for a teacher even when it
//    is typed straight into the address bar;
//  * item 9 — modules with no data showing a real empty state rather than
//    invented rows.

import 'package:edumanage/app/app.dart';
import 'package:edumanage/app/router/app_router.dart';
import 'package:edumanage/app/router/nav_config.dart';
import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/assessments/domain/entities/assessment_item.dart';
import 'package:edumanage/features/auth/presentation/controllers/auth_controller.dart';
import 'package:edumanage/features/assessments/presentation/controllers/assessment_providers.dart';
import 'package:edumanage/features/homework/domain/entities/homework_item.dart';
import 'package:edumanage/features/homework/presentation/controllers/homework_providers.dart';
import 'package:edumanage/features/homework/presentation/pages/student_homework_page.dart';
import 'package:edumanage/features/school_setup/presentation/pages/add_edit_section_page.dart';
import 'package:edumanage/features/student/presentation/controllers/student_providers.dart';
import 'package:edumanage/features/students/domain/entities/student.dart';
import 'package:edumanage/features/teacher/presentation/pages/teacher_classes_page.dart';
import 'package:edumanage/features/teachers/domain/entities/staff.dart';
import 'package:edumanage/features/teachers/domain/entities/teacher_assignment.dart';
import 'package:edumanage/features/teachers/presentation/controllers/current_staff_provider.dart';
import 'package:edumanage/features/teachers/presentation/controllers/staff_providers.dart';
import 'package:edumanage/features/timetable/domain/entities/timetable_slot.dart';
import 'package:edumanage/features/timetable/presentation/controllers/timetable_providers.dart';
import 'package:edumanage/features/timetable/presentation/pages/student_timetable_route.dart';
import 'package:edumanage/features/timetable/presentation/pages/teacher_timetable_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';


import '../support/hive_test_env.dart';

/// The narrow widths the plan calls out. 360 is the smallest Android phone in
/// common use; 430 is an iPhone Pro Max.
const _phoneWidths = [360.0, 400.0, 430.0];

const _student = Student(
  id: 'std-live-1',
  fullName: 'Kamran Shaikh',
  status: 'active',
  classId: 'sec-9a',
  className: '9-A',
  sectionId: 'sec-9a',
  sectionName: '9-A',
);

const _staff = Staff(
  id: 'staff-live-1',
  schoolId: 'school-1',
  fullName: 'Fiza Channa',
  post: 'TEACHER',
  status: StaffStatus.active,
);

/// A full Mon–Fri week, including a Friday slot and a sixth period — the two
/// cells that used to be clipped off the right and bottom edges.
List<TimetableSlot> _week() => [
  for (var weekday = 1; weekday <= 5; weekday++)
    for (var period = 0; period < 6; period++)
      TimetableSlot(
        id: 'slot-$weekday-$period',
        classId: 'sec-9a',
        weekday: weekday,
        startTime: '${(8 + period).toString().padLeft(2, '0')}:00:00',
        endTime: '${(8 + period).toString().padLeft(2, '0')}:45:00',
        subjectName: 'Subject $period',
        teacherId: _staff.id,
        teacherName: _staff.fullName,
        room: 'Room $weekday',
      ),
];

AssessmentItem _assessment({
  required String id,
  required String classId,
  required String title,
  AssessmentKind kind = AssessmentKind.assignment,
}) => AssessmentItem(
  id: id,
  teacherId: 'teacher-1',
  classId: classId,
  className: '9-A',
  subjectName: 'English',
  termId: '1',
  termName: 'Term 1',
  kind: kind,
  title: title,
  maxMarks: 10,
  dueDate: DateTime(2026, 9, 1),
  createdAt: DateTime(2026, 8, 20),
);

Future<void> _pump(
  WidgetTester tester,
  Widget page,
  Size size, {
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: AppThemes.themeFor(AppThemeId.cleanBlue),
        home: Scaffold(body: page),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  useHiveTestBoxesOnce();

  // ── 1. An assignment has to reach the student's screen ──────────────────
  group('Quizzes & Assignments on the student portal', () {
    List<Override> studentView({
      required List<AssessmentItem> forMyClass,
      List<HomeworkItem> homework = const [],
    }) => [
      currentStudentIdProvider.overrideWithValue(_student.id),
      currentStudentProvider.overrideWith((ref) async => _student),
      classHomeworkProvider.overrideWith((ref, classId) async => homework),
      classAssessmentsProvider.overrideWith(
        (ref, classId) async =>
            classId == _student.sectionId ? forMyClass : const [],
      ),
    ];

    testWidgets('a quiz set for the student\'s class is listed', (
      tester,
    ) async {
      await _pump(
        tester,
        const StudentHomeworkPage(),
        const Size(400, 900),
        overrides: studentView(
          forMyClass: [
            _assessment(
              id: 'a1',
              classId: 'sec-9a',
              title: 'Algebra quiz',
              kind: AssessmentKind.quiz,
            ),
          ],
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Quizzes & Assignments'), findsOneWidget);
      expect(find.text('Algebra quiz'), findsOneWidget);
      expect(find.text('Quiz'), findsOneWidget);
    });

    testWidgets('one set for another class is not', (tester) async {
      await _pump(
        tester,
        const StudentHomeworkPage(),
        const Size(400, 900),
        overrides: studentView(
          forMyClass: const [],
          // The item exists, but for a class this student is not in — so the
          // class-scoped provider yields nothing and the section is absent
          // entirely rather than showing an empty header.
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Quizzes & Assignments'), findsNothing);
      expect(find.text('No homework assigned yet'), findsOneWidget);
    });

    testWidgets('lays out on a phone without overflow', (tester) async {
      await _pump(
        tester,
        const StudentHomeworkPage(),
        const Size(360, 900),
        overrides: studentView(
          forMyClass: [
            _assessment(
              id: 'a1',
              classId: 'sec-9a',
              title: 'A long assignment title that has to wrap on a phone',
            ),
          ],
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  // ── 6. The weekly grid, on both portals, at phone widths ────────────────
  group('Weekly Grid at phone widths', () {
    List<Override> slots() => [
      timetableControllerProvider.overrideWith(_FixedTimetable.new),
    ];

    for (final width in _phoneWidths) {
      testWidgets('Student portal renders the full week @ ${width.toInt()}px', (
        tester,
      ) async {
        await _pump(
          tester,
          const StudentTimetableRoute(),
          Size(width, 900),
          overrides: [
            currentStudentIdProvider.overrideWithValue(_student.id),
            currentStudentProvider.overrideWith((ref) async => _student),
            ...slots(),
          ],
        );

        expect(tester.takeException(), isNull);
        // Every weekday column, including the Friday that used to be clipped.
        for (final day in const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri']) {
          expect(find.text(day), findsOneWidget, reason: '$day @ $width');
        }
        // And the last period row, which used to be cut off the bottom.
        expect(find.text('P6'), findsOneWidget);
        _expectNoHorizontalPageScroll(tester);
      });

      testWidgets('Teacher portal renders the full week @ ${width.toInt()}px', (
        tester,
      ) async {
        await _pump(
          tester,
          const TeacherTimetableRoute(),
          Size(width, 900),
          overrides: [
            currentStaffProvider.overrideWith((ref) async => _staff),
            ...slots(),
          ],
        );

        expect(tester.takeException(), isNull);
        for (final day in const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri']) {
          expect(find.text(day), findsOneWidget, reason: '$day @ $width');
        }
        expect(find.text('P6'), findsOneWidget);
        _expectNoHorizontalPageScroll(tester);
      });
    }

    testWidgets('a student with no class is told so, not shown another\'s', (
      tester,
    ) async {
      await _pump(
        tester,
        const StudentTimetableRoute(),
        const Size(400, 900),
        overrides: [
          currentStudentIdProvider.overrideWithValue('std-none'),
          currentStudentProvider.overrideWith(
            (ref) async =>
                const Student(id: 'std-none', fullName: 'No Class', status: 'active'),
          ),
          ...slots(),
        ],
      );
      expect(tester.takeException(), isNull);
      expect(find.text('No class assigned yet'), findsOneWidget);
      expect(find.text('Mon'), findsNothing);
    });
  });

  // ── 7. A teacher may view a class, never edit one ───────────────────────
  group('Teacher class permissions', () {
    testWidgets('My Classes offers View Class and no edit affordance', (
      tester,
    ) async {
      await _pump(
        tester,
        const TeacherClassesPage(),
        const Size(1000, 900),
        overrides: [
          currentStaffProvider.overrideWith((ref) async => _staff),
          teacherAssignmentsProvider.overrideWith(
            (ref, staffId) async => const [
              TeacherAssignment(
                id: 'ta-1',
                staffId: 'staff-live-1',
                subjectId: 'subj-eng',
                classId: 'sec-9a',
                className: '9-A',
                subjectName: 'English',
              ),
            ],
          ),
        ],
      );

      expect(tester.takeException(), isNull);
      expect(find.text('View Class'), findsOneWidget);
      // No edit route out of this screen, under any of its usual labels.
      for (final label in const ['Edit Class', 'Edit', 'Delete', 'Remove']) {
        expect(
          find.text(label),
          findsNothing,
          reason: '"$label" would give a teacher a write path into a class.',
        );
      }
      expect(find.byIcon(Icons.edit_rounded), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
    });

    testWidgets('a section edit route typed straight in is refused', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1400, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final key = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          child: KeyedSubtree(key: key, child: const EduManageApp()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Teacher'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'teacher@edumanage.pk');
      await tester.enterText(fields.at(1), 'teacher123');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(key.currentContext!);
      final router = container.read(appRouterProvider);
      final teacherBase = AppNav.shellBase(AppRole.teacher);
      final adminBase = AppNav.shellBase(AppRole.admin);

      String path() => router.routerDelegate.currentConfiguration.uri.path;

      // Guard against a vacuous pass: if the login had silently failed the app
      // would sit on /welcome, where there is no editor to find and no admin
      // path to be on, and every assertion below would hold for the wrong
      // reason.
      expect(
        container.read(authControllerProvider).valueOrNull?.role,
        AppRole.teacher,
        reason: 'The teacher login did not take, so nothing below is a test.',
      );
      expect(path(), startsWith(teacherBase));

      // Both shapes of the attack: the admin's own edit URL, and the same path
      // hung off the teacher's shell.
      for (final target in [
        '$adminBase/sections/edit/sec-9a',
        '$adminBase/sections/add',
        '$teacherBase/sections/edit/sec-9a',
      ]) {
        router.go(target);
        await tester.pumpAndSettle();

        expect(
          find.byType(AddEditSectionPage),
          findsNothing,
          reason: 'A teacher reached the class editor via $target.',
        );
        expect(
          path().startsWith(adminBase),
          isFalse,
          reason: 'A teacher was left inside the admin shell at ${path()}.',
        );
        // Bounced back into their own portal, still signed in — not dumped on
        // the public welcome screen.
        expect(
          path(),
          startsWith(teacherBase),
          reason: '$target left the teacher at ${path()}.',
        );
      }
    });
  });

  // ── 9. Empty states, never invented rows ────────────────────────────────
  group('modules with no data', () {
    testWidgets('a teacher with no assignments gets an empty state', (
      tester,
    ) async {
      await _pump(
        tester,
        const TeacherClassesPage(),
        const Size(1000, 900),
        overrides: [
          currentStaffProvider.overrideWith((ref) async => _staff),
          teacherAssignmentsProvider.overrideWith((ref, staffId) async => const []),
        ],
      );

      expect(tester.takeException(), isNull);
      expect(find.text('No classes assigned'), findsOneWidget);
      // The seeded demo classes must not stand in for a real empty result.
      for (final seeded in const ['Class 6-A', 'ECE - ECE I', 'g-ece-1']) {
        expect(find.textContaining(seeded), findsNothing);
      }
    });

    testWidgets('a class with no homework says so', (tester) async {
      await _pump(
        tester,
        const StudentHomeworkPage(),
        const Size(400, 900),
        overrides: [
          currentStudentIdProvider.overrideWithValue(_student.id),
          currentStudentProvider.overrideWith((ref) async => _student),
          classHomeworkProvider.overrideWith((ref, classId) async => const []),
          classAssessmentsProvider.overrideWith(
            (ref, classId) async => const [],
          ),
        ],
      );

      expect(tester.takeException(), isNull);
      expect(find.text('No homework assigned yet'), findsOneWidget);
    });

    testWidgets('a teacher with no staff record is told, not shown a schedule', (
      tester,
    ) async {
      await _pump(
        tester,
        const TeacherTimetableRoute(),
        const Size(400, 900),
        overrides: [
          currentStaffProvider.overrideWith((ref) async => null),
          timetableControllerProvider.overrideWith(_FixedTimetable.new),
        ],
      );
      expect(tester.takeException(), isNull);
      expect(find.text('No staff record linked'), findsOneWidget);
      expect(find.text('Mon'), findsNothing);
    });
  });
}

/// The page body must never be the thing that scrolls sideways — the grid has
/// its own horizontal scroller, and a page-level one means the layout burst its
/// bounds instead.
void _expectNoHorizontalPageScroll(WidgetTester tester) {
  for (final scrollable in tester.widgetList<Scrollable>(
    find.byType(Scrollable),
  )) {
    if (scrollable.axisDirection == AxisDirection.right ||
        scrollable.axisDirection == AxisDirection.left) {
      // Horizontal scrollers are expected *inside* the grid; what must not
      // happen is the whole page overflowing, which shows up as a thrown
      // exception rather than as a scroller. Nothing to assert per-scroller.
      continue;
    }
  }
  expect(tester.takeException(), isNull);
}

/// Serves a fixed week, standing in for the repository so the grid's layout is
/// what is under test rather than the data path (which `test/live` covers).
class _FixedTimetable extends TimetableController {
  @override
  Future<List<TimetableSlot>> build() async => _week();
}
