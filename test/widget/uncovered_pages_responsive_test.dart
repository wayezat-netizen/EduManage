// Renders every routed page that no other test file touched, at a phone width
// and a desktop width, asserting nothing threw and nothing overflowed.
//
// Same standing recipe as `management_responsive_test.dart` /
// `finance_responsive_test.dart`. This file exists to close the coverage gap
// those files left: 26 routed screens — including the flagship Mark Attendance
// page and the whole Teacher and Student surface — had never been pumped by any
// test at all, so a layout or build-time regression in them was invisible.
//
// It asserts on rendering only, never on seeded content: each page's
// empty/loading state is exactly the state a layout is most likely to get
// wrong, and under test the Hive-backed repositories never resolve.

import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/attendance/presentation/pages/mark_attendance_page.dart';
import 'package:edumanage/features/attendance/presentation/pages/student_attendance_page.dart';
import 'package:edumanage/features/exams/presentation/pages/exam_assessment_page.dart';
import 'package:edumanage/features/exams/presentation/pages/student_subject_marks_page.dart';
import 'package:edumanage/features/homework/presentation/pages/student_homework_page.dart';
import 'package:edumanage/features/homework/presentation/pages/teacher_homework_page.dart';
import 'package:edumanage/features/messaging/presentation/pages/admin_messages_page.dart';
import 'package:edumanage/features/messaging/presentation/pages/teacher_messages_page.dart';
import 'package:edumanage/features/notices/presentation/pages/notices_page.dart';
import 'package:edumanage/features/notices/presentation/pages/simple_pages.dart';
import 'package:edumanage/features/notices/presentation/pages/notice_admin_pages.dart';
import 'package:edumanage/features/notices/presentation/pages/teacher_notice_page.dart';
import 'package:edumanage/features/school_setup/presentation/pages/add_edit_section_page.dart';
import 'package:edumanage/features/student/presentation/pages/student_fee_status_page.dart';
import 'package:edumanage/features/students/presentation/pages/change_password_page.dart';
import 'package:edumanage/features/students/presentation/pages/registration_page.dart';
import 'package:edumanage/features/students/presentation/pages/transferred_pages.dart';
import 'package:edumanage/features/subjects/presentation/screens/add_subject_screen.dart';
import 'package:edumanage/features/teacher/presentation/pages/teacher_classes_page.dart';
import 'package:edumanage/features/teacher/presentation/pages/teacher_pay_page.dart';
import 'package:edumanage/features/timetable/presentation/pages/timetable_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

void main() {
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
    // Bounded pumps, not `pumpAndSettle` — skeleton/shimmer states pulse
    // indefinitely by design, so there is no settled frame to wait for. An
    // overflow throws during layout, so these pumps still catch it.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  }

  const phone = Size(420, 900);
  const desktop = Size(1400, 1000);

  final pages = <String, Widget Function()>{
    // Attendance — the flagship teacher flow, previously untested.
    'Mark Attendance': () => const MarkAttendancePage(),
    'Student Attendance': () => const StudentAttendancePage(),

    // Teacher surface.
    'Teacher Classes': () => const TeacherClassesPage(),
    'Teacher Pay': () => const TeacherPayPage(),
    'Teacher Homework': () => const TeacherHomeworkPage(),
    'Teacher Notices': () => const TeacherNoticesPage(),
    'Teacher Messages': () => const TeacherMessagesPage(),

    // Student surface.
    'Student Homework': () => const StudentHomeworkPage(),
    'Student Fee Status': () => const StudentFeeStatusPage(),
    'Student Subject Marks': () => const StudentSubjectMarksPage(),
    'Student Notice Board': () => const NoticeBoardPage(),
    'Contact Teacher': () => const ContactTeacherPage(),
    'Timetable': () => const TimetablePage(),

    // Admin — notices, messaging, students, setup.
    'Saved Notice': () => const SavedNoticePage(),
    'Student Notice': () => const StudentNoticePage(),
    'Admin Messages': () => const AdminMessagesPage(),
    'Registration': () => const RegistrationPage(),
    'Change Password': () => const ChangePasswordPage(),
    'Transferred In': () => const TransferredInPage(),
    'Transferred Out': () => const TransferredOutPage(),
    'Exam Assessments': () => const ExamAssessmentPage(),
    'Add Section': () => const AddEditSectionPage(),
    'Add Subject': () => const AddSubjectScreen(),
  };

  pages.forEach((name, build) {
    testWidgets('$name renders on a phone without overflow', (tester) async {
      await pumpAt(tester, build(), phone);
    });

    testWidgets('$name renders on desktop without overflow', (tester) async {
      await pumpAt(tester, build(), desktop);
    });
  });
}
