/// go_router configuration.
///
/// Routes are generated from [AppNav] (data-driven), and a single [redirect]
/// guard enforces auth + role scoping — defense in depth alongside Postgres RLS.
library;

import '../../features/school_setup/presentation/pages/add_edit_section_page.dart';
import '../../features/school_setup/domain/entities/section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/feature_placeholder.dart';
import '../../features/attendance/presentation/pages/mark_attendance_page.dart';
import '../../features/attendance/presentation/pages/student_attendance_page.dart';
import '../../features/attendance/presentation/pages/attendance_admin_pages.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../../features/auth/presentation/pages/force_change_password_screen.dart';
import '../../features/auth/presentation/pages/login_screen.dart';
import '../../features/auth/presentation/pages/welcome_screen.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/finance/presentation/pages/challan_page.dart';
import '../../features/finance/presentation/pages/challan_print_page.dart';
import '../../features/finance/presentation/pages/class_fee_plan_page.dart';
import '../../features/finance/presentation/pages/complete_fee_reports_page.dart';
import '../../features/finance/presentation/pages/finance_dashboard_page.dart';
import '../../features/finance/presentation/pages/new_admission_page.dart';
import '../../features/finance/presentation/pages/new_classes_page.dart';
import '../../features/finance/presentation/pages/scholarship_page.dart';
import '../../features/finance/presentation/pages/scholarships_given_page.dart';
import '../../features/finance/presentation/pages/student_fee_plan_page.dart';
import '../../features/finance/presentation/pages/yearly_reports_page.dart';
import '../../features/exams/presentation/pages/exam_list_page.dart';
import '../../features/exams/presentation/pages/exam_assessment_page.dart';
import '../../features/class_performance/presentation/pages/class_performance_page.dart'
    as legacy_class_performance;
import '../../features/exams/presentation/pages/marks_entry_page.dart';
import '../../features/exams/presentation/pages/promotion_page.dart';
import '../../features/exams/presentation/pages/report_card_page.dart';
import '../../features/exams/presentation/pages/results_page.dart';
import '../../features/exams/presentation/pages/student_subject_marks_page.dart';
import '../../features/exams/presentation/pages/shared_exam_pages.dart';
import '../../features/exams/presentation/pages/board_pages.dart';
import '../../features/exams/presentation/pages/cambridge_pages.dart';
import '../../features/exams/presentation/pages/class_performance_page.dart';
import '../../features/exams/presentation/pages/junior_pages.dart';
import '../../features/exams/presentation/pages/student_performance_page.dart';
import '../../features/exams/presentation/pages/middle_pages.dart';
import '../../features/homework/presentation/pages/teacher_homework_page.dart';
import '../../features/homework/presentation/pages/student_homework_page.dart';
import '../../features/teacher/presentation/pages/teacher_remarks_page.dart';
import '../../features/cmr/presentation/pages/cmr_page.dart';
import '../../features/finance/presentation/pages/payment_verification_page.dart';
import '../../features/students/presentation/pages/class_section_student_directory_page.dart';
import '../../features/students/presentation/pages/family_directory_page.dart';
import '../../features/assessments/presentation/pages/teacher_assessments_page.dart';
import '../../features/assessments/presentation/pages/assessment_weightage_page.dart';
import '../../features/notices/presentation/pages/notices_page.dart';
import '../../features/student/presentation/pages/student_dashboard_page.dart';
import '../../features/student/presentation/pages/student_fee_status_page.dart';
import '../../features/teacher/presentation/pages/teacher_dashboard_page.dart';
import '../../features/teacher/presentation/pages/teacher_pay_page.dart';
import '../../features/teacher/presentation/pages/teacher_classes_page.dart';
import '../../features/teacher/presentation/pages/teacher_students_page.dart';
import '../../features/timetable/presentation/pages/student_timetable_route.dart';
import '../../features/teachers/presentation/pages/staff_list_page.dart';
import '../../features/teachers/presentation/pages/staff_extra_pages.dart';
import '../../features/teachers/presentation/pages/staff_detail_page.dart';
import '../../features/teachers/domain/entities/staff.dart';
import '../../features/notices/presentation/pages/notice_admin_pages.dart';
import '../../features/notices/presentation/pages/simple_pages.dart';
import '../../features/notices/presentation/pages/teacher_notice_page.dart';
import '../../features/messaging/domain/entities/sms_message.dart';
import '../../features/messaging/presentation/pages/sms_pages.dart';
import '../../features/messaging/presentation/pages/teacher_messages_page.dart';
import '../../features/messaging/presentation/pages/admin_messages_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/settings/presentation/pages/my_profile_page.dart';
import '../../features/timetable/presentation/pages/teacher_timetable_route.dart';
import '../../features/school_setup/presentation/pages/sections_page.dart';
import '../../features/school_setup/presentation/pages/classes_page.dart';
import '../../features/school_setup/presentation/pages/academic_years_page.dart';
import '../../features/school_setup/presentation/pages/terms_page.dart';
import '../../features/school_setup/presentation/pages/school_directory_page.dart';
import '../../features/school_setup/presentation/pages/organization_directory_page.dart';
import '../../features/students/data/repositories/mock/mock_student_data.dart'
    show StudentStatus;
import '../../features/students/domain/entities/registration.dart';
import '../../features/students/presentation/pages/students_overview_page.dart';
import '../../features/students/presentation/pages/registration_page.dart';
import '../../features/students/presentation/pages/admission_queue_page.dart';
import '../../features/students/presentation/pages/admission_flow_page.dart';
import '../../features/students/presentation/pages/add_fee_plan_page.dart';
import '../../features/students/presentation/pages/graduated_students_page.dart';
import '../../features/students/presentation/pages/change_password_page.dart';
import '../../features/students/presentation/pages/old_student_registration_page.dart';
import '../../features/students/presentation/pages/transferred_pages.dart';
import '../../features/subjects/presentation/screens/subjects_list_screen.dart';
import '../../features/subjects/presentation/screens/edit_subject_screen.dart';
import '../../features/subjects/presentation/screens/add_subject_screen.dart';
import '../../features/subjects/data/subject_model.dart';
import '../../features/testing/presentation/pages/submit_test_page.dart';
import '../../features/testing/presentation/pages/teacher_test_review_page.dart';
import 'app_shell.dart';
import 'nav_config.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  // Re-run redirects whenever the auth state changes.
  final refresh = ValueNotifier(0);
  ref.listen(authControllerProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/welcome',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      if (auth.isLoading) return null; // wait for session resolution

      final user = auth.valueOrNull;
      final loc = state.matchedLocation;
      // Screens a signed-out user is allowed to see.
      final isPublic = loc == '/welcome' || loc == '/login';

      if (user == null) return isPublic ? null : '/welcome';

      // FORCE PASSWORD CHANGE CHECK:
      if (user.needsPasswordChange) {
        if (loc != '/force-change-password') {
          return '/force-change-password';
        }
        return null;
      }

      // If user doesn't need password change but tries to access the force screen, redirect them back.
      if (loc == '/force-change-password') {
        final base = AppNav.shellBase(user.role);
        return '$base/dashboard';
      }

      final base = AppNav.shellBase(user.role);
      // Signed in but on a public page or root → send to their dashboard.
      if (isPublic || loc == '/') return '$base/dashboard';
      // Block deep-linking into another role's shell.
      if (!loc.startsWith(base)) return '$base/dashboard';
      return null;
    },
    routes: [
      GoRoute(
        path: '/welcome',
        pageBuilder: (_, state) =>
            _fadeThroughPage(state, const WelcomeScreen()),
      ),
      GoRoute(
        path: '/login',
        redirect: (_, state) {
          // A bare or unrecognised `/login` has no portal to check against, so
          // the wrong-portal guard in signIn() silently switches off. Send
          // those back to the picker instead of serving an unguarded form.
          final role = state.uri.queryParameters['role'];
          return _loginRoles.contains(role) ? null : '/welcome';
        },
        pageBuilder: (_, state) => _fadeThroughPage(
          state,
          LoginScreen(role: state.uri.queryParameters['role'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/force-change-password',
        builder: (context, state) => const ForceChangePasswordScreen(),
      ),
      for (final role in _shellRoles) _shellRouteFor(ref, role),
    ],
  );
});

/// Cinematic fade-through for the public routes (welcome ↔ each role's login).
/// The outgoing screen falls back and dissolves while the incoming one rises
/// into focus — the two never slide past each other, so no matter which portal
/// is picked the hand-off reads the same. Instant under "reduce motion".
CustomTransitionPage<void> _fadeThroughPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    // Short on purpose: a half-second hand-off between two screens is felt as
    // lag, not polish. Long enough to read as a transition, short enough that
    // the next screen is interactive almost immediately.
    transitionDuration: const Duration(milliseconds: 240),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      // Incoming: a very short hold so the old screen can clear, then focus.
      final enter = CurvedAnimation(
        parent: animation,
        curve: const Interval(0.15, 1, curve: Cubic(0.2, 0.0, 0.0, 1.0)),
      );
      // Outgoing: recede slightly and dissolve.
      final exit = CurvedAnimation(
        parent: secondaryAnimation,
        curve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: Tween<double>(begin: 1, end: 0).animate(exit),
        child: ScaleTransition(
          scale: Tween<double>(begin: 1, end: 0.96).animate(exit),
          child: FadeTransition(
            opacity: enter,
            child: ScaleTransition(
              scale: Tween<double>(begin: 1.03, end: 1).animate(enter),
              // Rasterise the page once and composite it through the
              // transition, instead of repainting it on every frame.
              child: RepaintBoundary(child: child),
            ),
          ),
        ),
      );
    },
  );
}

/// The portals the welcome screen offers, and the only `role` values `/login`
/// accepts — each maps to an [AppRole] that `signIn` enforces.
const _loginRoles = {'admin', 'teacher', 'student'};

/// Every role owns a shell (build_plan §1.1: admin, teacher, student, finance).
const _shellRoles = [
  AppRole.admin,
  AppRole.teacher,
  AppRole.student,
  AppRole.finance,
];

ShellRoute _shellRouteFor(Ref ref, AppRole role) {
  final base = AppNav.shellBase(role);
  return ShellRoute(
    builder: (context, state, child) {
      final user = ref.read(authControllerProvider).valueOrNull;
      if (user == null) return const SizedBox.shrink();
      return AppShell(user: user, child: child);
    },
    routes: [
      for (final item in AppNav.leavesFor(role))
        GoRoute(
          path: '$base/${item.path}',
          builder: (context, state) => _pageFor(role, item, state),
        ),
      GoRoute(
        path: '$base/my-profile',
        builder: (context, state) => const MyProfilePage(),
      ),
      if (role == AppRole.admin || role == AppRole.finance)
        GoRoute(
          path: '$base/challans/print',
          builder: (context, state) => ChallanPrintPage(
            challanId: state.uri.queryParameters['id'],
            className: state.uri.queryParameters['class'],
          ),
        ),
      // "View Challan" from the student's Fee Status list. The id travels in
      // the query string, so a hard refresh on this page re-resolves the
      // challan instead of losing it with the navigator's `extra`.
      if (role == AppRole.student)
        GoRoute(
          path: studentChallanRoute,
          builder: (context, state) => StudentChallanRoutePage(
            challanId: state.uri.queryParameters['id'],
          ),
        ),
      // A generated report must have a stable, full-page view instead of a
      // dialog. The selection pages pass the computed exam result in `extra`.
      if (role == AppRole.admin)
        GoRoute(
          path: '$base/report-card/view',
          // `extra` is null on a browser refresh / deep link — the page renders
          // an empty state for that rather than the cast throwing.
          builder: (context, state) =>
              ReportCardDetailPage(data: state.extra as ReportCardRouteData?),
        ),
      if (role == AppRole.admin || role == AppRole.finance)
        GoRoute(
          path: '$base/reports-complete/view',
          builder: (context, state) => CompleteFeeReportsPage(
            initialReportIndex:
                int.tryParse(state.uri.queryParameters['report'] ?? '') ?? 0,
            dedicatedView: true,
          ),
        ),
      // Subjects edit/add need paths leavesFor() can't produce
      // (it only generates static paths from NavItem.path) — admin only.
      if (role == AppRole.admin)
        GoRoute(
          path: '$base/subjects/edit/:id',
          builder: (context, state) => EditSubjectScreen(
            subjectId: state.pathParameters['id']!,
            initial: state.extra as SubjectModel?,
          ),
        ),
      if (role == AppRole.admin)
        GoRoute(
          path: '$base/subjects/add',
          builder: (context, state) => const AddSubjectScreen(),
        ),
      // Staff / Teacher read-only detail, reached from the Staff Dashboard and
      // Teachers list by clicking a name.
      if (role == AppRole.admin)
        GoRoute(
          path: '$base/staff/detail/:id',
          builder: (context, state) => StaffDetailPage(
            staffId: state.pathParameters['id']!,
            initial: state.extra as Staff?,
          ),
        ),
      // Guided Admission flow (Challan → Approval → Fee Plan → Scholarship),
      // launched from the Admission queue with the Registration passed via extra.
      if (role == AppRole.admin)
        GoRoute(
          path: '$base/admission/process',
          // `extra` is null on a browser refresh / deep link. The flow cannot
          // be rebuilt from the URL alone, so point back at the queue instead
          // of letting the cast throw.
          builder: (context, state) {
            final registration = state.extra as Registration?;
            if (registration == null) {
              return const EmptyState(
                icon: Icons.how_to_reg_rounded,
                title: 'No application selected',
                message:
                    'Open an application from the Admission queue to process '
                    'it.',
              );
            }
            return AdmissionFlowPage(registration: registration);
          },
        ),
      if (role == AppRole.admin)
        GoRoute(
          path: '$base/sections/add',
          builder: (context, state) => const AddEditSectionPage(),
        ),

      if (role == AppRole.admin)
        GoRoute(
          path: '$base/sections/edit/:id',
          builder: (context, state) => AddEditSectionPage(
            sectionId: state.pathParameters['id'],
            initial: state.extra as Section?,
          ),
        ),
    ],
  );
}

/// The class performance report, with any `?class=&term=&month=` selection
/// applied. `month=term` (or a missing month) means the whole-term sheet; a
/// month is `YYYY-MM`. Unparseable values simply fall back to the page's own
/// defaults rather than failing the navigation.
Widget _performanceReport(GoRouterState state, String curriculumType) {
  final q = state.uri.queryParameters;
  final classId = q['class'];
  final termId = q['term'];

  final rawMonth = q['month'];
  DateTime? month;
  if (rawMonth != null && rawMonth != 'term') {
    final parts = rawMonth.split('-');
    final year = parts.length == 2 ? int.tryParse(parts[0]) : null;
    final m = parts.length == 2 ? int.tryParse(parts[1]) : null;
    if (year != null && m != null && m >= 1 && m <= 12) {
      month = DateTime(year, m);
    }
  }

  // Dashboard's "Get Result" already picked class + term — skip the picker
  // screen entirely and open the actual sheet directly, on its own page.
  if (classId != null && termId != null) {
    return ClassPerformanceReportPage(
      curriculumType: curriculumType,
      classId: classId,
      termId: termId,
      month: month,
    );
  }

  // Reached from the sidebar nav (no selection yet) — show the pickers.
  return ClassPerformancePage(
    curriculumType: curriculumType,
    initialClassId: classId,
    initialTermId: termId,
    initialMonth: month,
  );
}

/// Resolves a (role, nav leaf) to its screen. Built pages are wired here;
/// everything else falls back to [FeaturePlaceholder] so the app is never blank.
Widget _pageFor(AppRole role, NavItem item, GoRouterState state) =>
    switch ((role, item.path)) {
  // Admin (unowned surface, §4D) — generic skeleton dashboard for now.
  (AppRole.admin, 'dashboard') => const DashboardPage(),
  (AppRole.admin, 'school-profile') => const SchoolDirectoryPage(),
  // The dashboard's global search hands its query over as `?q=`.
  (AppRole.admin, 'students') => StudentsOverviewPage(
    initialQuery: state.uri.queryParameters['q'],
  ),
  // Admission pipeline (audit §B.2): Registration (stage 1) → Admission queue
  // (stage 2, approve/reject/reconsider).
  (AppRole.admin, 'registration') => const RegistrationPage(),
  (AppRole.admin, 'admission') => const AdmissionQueuePage(),
  (AppRole.admin, 'add-student-fee') => const AddFeePlanPage(),
  (AppRole.admin, 'change-password') => const ChangePasswordPage(),
  (AppRole.admin, 'old-student-registration') =>
    const OldStudentRegistrationPage(),
  (AppRole.admin, 'students-transferred-in') => const TransferredInPage(),
  (AppRole.admin, 'students-transferred-out') => const TransferredOutPage(),
  // Student status views reuse the same table, filtered by lifecycle status.
  (AppRole.admin, 'rejected') => const StudentsOverviewPage(
    statusFilter: StudentStatus.rejected,
  ),
  (AppRole.admin, 'expelled-left') => const StudentsOverviewPage(
    statusFilter: StudentStatus.expelled,
  ),
  (AppRole.admin, 'graduated') => const GraduatedStudentsPage(),
  (AppRole.admin, 'freezed') => const StudentsOverviewPage(
    statusFilter: StudentStatus.frozen,
  ),
  (AppRole.admin, 'sections') => const SectionsPage(),
  (AppRole.admin, 'classes') => const ClassesPage(),
  (AppRole.admin, 'academic-year') => const AcademicYearsPage(),
  (AppRole.admin, 'terms') => const TermsPage(),
  (AppRole.admin, 'departments') => const OrganisationDirectoryPage(
    posts: false,
  ),
  (AppRole.admin, 'posts') => const OrganisationDirectoryPage(posts: true),
  (AppRole.admin, 'exam-assessments') => const ExamAssessmentPage(),
  (AppRole.admin, 'class-performance') =>
      const legacy_class_performance.ClassPerformancePage(),
  (AppRole.admin, 'assessment-weightages') => const AssessmentWeightagePage(),
  (AppRole.admin, 'subjects') => const SubjectsListScreen(),
  // Teachers/Staff management (audit §2). One entity + form, filtered views.
  (AppRole.admin, 'teachers') => const StaffListPage(view: StaffView.teaching),
  (AppRole.admin, 'staff-dashboard') => const StaffDashboardPage(),
  (AppRole.admin, 'add-new-teacher') => const AddStaffPage(nonTeaching: false),
  (AppRole.admin, 'staff-non-teaching') => const StaffListPage(
    view: StaffView.nonTeaching,
  ),
  (AppRole.admin, 'add-new-staff') => const AddStaffPage(nonTeaching: true),
  (AppRole.admin, 'staff-vacated') => const StaffListPage(
    view: StaffView.vacated,
  ),
  (AppRole.admin, 'staff-transferred-in') => const StaffTransfersPage(
    inbound: true,
  ),
  (AppRole.admin, 'staff-transferred-out') => const StaffTransfersPage(
    inbound: false,
  ),
  // Administrator (privilege layer derived from Staff).
  (AppRole.admin, 'administrator') => const AdministratorPage(),
  (AppRole.admin, 'add-administrator') => const AddAdministratorPage(),
  // Notice Board (audit §7) — shared notices module, admin faces.
  (AppRole.admin, 'notice') => const NoticePage(),
  (AppRole.admin, 'saved-notice') => const SavedNoticePage(),
  (AppRole.admin, 'add-notice') => const AddNoticePage(),
  (AppRole.admin, 'student-notice') => const StudentNoticePage(),
  // SMS one-way broadcast (audit §B.6).
  (AppRole.admin, 'sms-to-student') => const SendSmsPage(
    recipientGroup: SmsRecipient.student,
  ),
  (AppRole.admin, 'sms-to-teacher') => const SendSmsPage(
    recipientGroup: SmsRecipient.teacher,
  ),
  (AppRole.admin, 'sms-to-staff') => const SendSmsPage(
    recipientGroup: SmsRecipient.staff,
  ),
  (AppRole.admin, 'view-sms') => const ViewSmsPage(),
  // Phase 4: real two-way messaging inbox with teachers.
  (AppRole.admin, 'messages') => const AdminMessagesPage(),
  // Settings (shared by every role — the page itself is role-agnostic).
  (_, 'settings') => const SettingsPage(),
  // Attendance (audit §B.5). Edit reuses the shared Mark screen (date + roster
  // + save); Reports + Holidays are admin-specific.
  (AppRole.admin, 'attendance-marking') => const MarkAttendancePage(),
  (AppRole.admin, 'edit-attendance') => const MarkAttendancePage(),
  (AppRole.admin, 'attendance-reports') => const AttendanceReportsPage(),
  (AppRole.admin, 'holidays') => const HolidaysPage(),
  // Nav puts this leaf in the shared fee-plan group, so it has to resolve for
  // the Finance role's own sidebar too — it was falling through to the
  // placeholder there.
  (AppRole.finance || AppRole.admin, 'fee-verification') =>
    const PaymentVerificationPage(),
  (AppRole.admin, 'student-directory') => const ClassSectionStudentDirectoryPage(),
  (AppRole.admin, 'family-directory') => const FamilyDirectoryPage(),
  (AppRole.admin, 'teacher-remarks') => const TeacherRemarksPage(),
  // Class Management Report — one page, reached by both the admin (oversight)
  // and the teacher (who fills it in).
  (AppRole.admin || AppRole.teacher, 'cmr') => const CmrPage(),
  // Teacher (Saba).
  (AppRole.teacher, 'dashboard') => const TeacherDashboardPage(),
  (AppRole.teacher, 'pay') => const TeacherPayPage(),
  (AppRole.teacher, 'attendance') => const MarkAttendancePage(),
  (AppRole.teacher, 'timetable') => const TeacherTimetableRoute(),
  (AppRole.teacher, 'classes') => const TeacherClassesPage(),
  (AppRole.teacher, 'students') => const TeacherStudentsPage(),
  (AppRole.teacher, 'remarks') => const TeacherRemarksPage(),
  // Teacher enters marks across their classes (curriculum chosen in-page).
  (AppRole.teacher, 'marks') => const MarksEntryPage(),
  (AppRole.teacher, 'homework') => const TeacherHomeworkPage(),
  (AppRole.teacher, 'assessments') => const TeacherAssessmentsPage(),
  // NEW: teacher reviews/grades student test submissions.
  (AppRole.teacher, 'test-review') => const TeacherTestReviewPage(),
  // Teacher notices — view staff notices + post to their own classes' students.
  (AppRole.teacher, 'notices') => const TeacherNoticesPage(),
  // Phase 4: two-way messaging with students and the admin front office.
  (AppRole.teacher, 'messages') => const TeacherMessagesPage(),
  // Student (Ayesha).
  (AppRole.student, 'dashboard') => const StudentDashboardPage(),
  (AppRole.student, 'attendance') => const StudentAttendancePage(),
  (AppRole.student, 'notices') => const NoticeBoardPage(),
  (AppRole.student, 'timetable') => const StudentTimetableRoute(),
  (AppRole.student, 'fees') => const StudentFeeStatusPage(),
  (AppRole.student, 'homework') => const StudentHomeworkPage(),
  // NEW: student submits quiz/assignment/test files.
  (AppRole.student, 'submit-test') => const SubmitTestPage(),
  (AppRole.student, 'contact') => const ContactTeacherPage(),
  // Student read-only exam views (their own record).
  (AppRole.student, 'marks') => const StudentSubjectMarksPage(),
  (AppRole.student, 'reportcard') => const ReportCardPage(),
  (AppRole.student, 'performance') => const StudentOwnPerformancePage(),
  // Examination (audit Part A.4: four separate curriculum systems over one
  // shared engine). Admin owns the management screens; each nav section's path
  // prefix selects the curriculum.
  (AppRole.admin, 'junior-exams') => const ExamListPage(
    curriculumType: CurriculumType.junior,
  ),
  (AppRole.admin, 'junior-marks') => const MarksEntryPage(
    curriculumType: CurriculumType.junior,
  ),
  (AppRole.admin, 'junior-results') => const ResultsPage(
    curriculumType: CurriculumType.junior,
  ),
  (AppRole.admin, 'middle-exams') => const ExamListPage(
    curriculumType: CurriculumType.middle,
  ),
  (AppRole.admin, 'middle-marks') => const MarksEntryPage(
    curriculumType: CurriculumType.middle,
  ),
  (AppRole.admin, 'middle-results') => const ResultsPage(
    curriculumType: CurriculumType.middle,
  ),
  (AppRole.admin, 'board-exams') => const ExamListPage(
    curriculumType: CurriculumType.board,
  ),
  (AppRole.admin, 'board-marks') => const MarksEntryPage(
    curriculumType: CurriculumType.board,
  ),
  (AppRole.admin, 'board-results') => const ResultsPage(
    curriculumType: CurriculumType.board,
  ),
  (AppRole.admin, 'cambridge-exams') => const ExamListPage(
    curriculumType: CurriculumType.cambridge,
  ),
  (AppRole.admin, 'cambridge-marks') => const MarksEntryPage(
    curriculumType: CurriculumType.cambridge,
  ),
  (AppRole.admin, 'cambridge-results') => const ResultsPage(
    curriculumType: CurriculumType.cambridge,
  ),
  (AppRole.admin, 'report-card') => const ReportCardPage(),
  (AppRole.admin, 'promotion') => const PromotionPage(),
  // NOTE: 'academic-year' and 'terms' are routed to the School Setup pages
  // (AcademicYearsPage / TermsPage) above, per nav_config §4.1 — they live under
  // School Setup, not Examination.
  // Junior enrichment (audit §B.8).
  (AppRole.admin, 'junior-performance') => const MyPerformanceDurationPage(),
  (AppRole.admin, 'junior-add-point') => const AddPointPage(),
  (AppRole.admin, 'junior-point-system') => const PointSystemPage(),
  (AppRole.admin, 'junior-extra-classes') => const ExtraClassesPage(),
  (AppRole.admin, 'junior-syllabus') => const SyllabusPage(),
  (AppRole.admin, 'junior-annual') => const AnnualResultsPage(
    curriculumType: CurriculumType.junior,
  ),
  // The monthly / term class tables. One page per curriculum; the period
  // picker inside it chooses which of the two sheets is shown.
  // `?class=&term=&month=` prefills the pickers — how the dashboard's Easy My
  // Performance card opens the full sheet for the selection it summarised.
  (AppRole.admin, 'junior-performance-report') => _performanceReport(
    state,
    CurriculumType.junior,
  ),
  (AppRole.admin, 'middle-performance-report') => _performanceReport(
    state,
    CurriculumType.middle,
  ),
  (AppRole.admin, 'board-performance-report') => _performanceReport(
    state,
    CurriculumType.board,
  ),
  (AppRole.admin, 'cambridge-performance-report') => _performanceReport(
    state,
    CurriculumType.cambridge,
  ),
  // Middle reports (audit §B.3).
  (AppRole.admin, 'middle-success-table') => const ClassSuccessTablePage(),
  (AppRole.admin, 'middle-add-point') => const AddPointPage(
    curriculumType: CurriculumType.middle,
  ),
  (AppRole.admin, 'middle-performance') => const MyPerformanceDurationPage(
    curriculumType: CurriculumType.middle,
  ),
  (AppRole.admin, 'middle-point-system') => const PointSystemPage(
    curriculumType: CurriculumType.middle,
  ),
  (AppRole.admin, 'middle-extra-classes') => const ExtraClassesPage(
    curriculumType: CurriculumType.middle,
  ),
  (AppRole.admin, 'middle-syllabus') => const SyllabusPage(
    curriculumType: CurriculumType.middle,
  ),
  (AppRole.admin, 'middle-fail-students') => const FailStudentsPage(),
  (AppRole.admin, 'middle-annual') => const AnnualResultsPage(
    curriculumType: CurriculumType.middle,
  ),
  // Board structures (audit §B.3).
  (AppRole.admin, 'board-add-exam') => const AddBoardExamPage(),
  (AppRole.admin, 'board-groups') => const BoardGroupsPage(),
  (AppRole.admin, 'board-subjects') => const SubjectCatalogPage(
    curriculumType: CurriculumType.board,
  ),
  (AppRole.admin, 'board-registry') => const StudentRegistryPage(),
  (AppRole.admin, 'board-annual') => const AnnualResultsPage(
    curriculumType: CurriculumType.board,
  ),
  (AppRole.admin, 'board-add-point') => const AddPointPage(
    curriculumType: CurriculumType.board,
  ),
  (AppRole.admin, 'board-performance') => const MyPerformanceDurationPage(
    curriculumType: CurriculumType.board,
  ),
  (AppRole.admin, 'board-point-system') => const PointSystemPage(
    curriculumType: CurriculumType.board,
  ),
  (AppRole.admin, 'board-extra-classes') => const ExtraClassesPage(
    curriculumType: CurriculumType.board,
  ),
  (AppRole.admin, 'board-syllabus') => const SyllabusPage(
    curriculumType: CurriculumType.board,
  ),
  // Cambridge structures (audit §B.3).
  (AppRole.admin, 'cambridge-start') => const StartCambridgeExamPage(),
  (AppRole.admin, 'cambridge-add-students') => const CambridgeAddStudentsPage(),
  (AppRole.admin, 'cambridge-subjects') => const SubjectCatalogPage(
    curriculumType: CurriculumType.cambridge,
  ),
  (AppRole.admin, 'cambridge-annual') => const AnnualResultsPage(
    curriculumType: CurriculumType.cambridge,
  ),
  (AppRole.admin, 'cambridge-add-point') => const AddPointPage(
    curriculumType: CurriculumType.cambridge,
  ),
  (AppRole.admin, 'cambridge-performance') => const MyPerformanceDurationPage(
    curriculumType: CurriculumType.cambridge,
  ),
  (AppRole.admin, 'cambridge-point-system') => const PointSystemPage(
    curriculumType: CurriculumType.cambridge,
  ),
  (AppRole.admin, 'cambridge-extra-classes') => const ExtraClassesPage(
    curriculumType: CurriculumType.cambridge,
  ),
  (AppRole.admin, 'cambridge-syllabus') => const SyllabusPage(
    curriculumType: CurriculumType.cambridge,
  ),
  // Finance (Wayez). The content pages are shared by the Finance role's own
  // shell AND the Admin "Fees & Finance" section — nav_config reuses the same
  // NavItems for both (build_plan §3.1: admin has full finance access), so they
  // must resolve for either role. Only the dashboard differs (Admin gets its
  // own DashboardPage, matched above; Finance gets the finance KPIs).
  (AppRole.finance, 'dashboard') => const FinanceDashboardPage(),
  (AppRole.finance || AppRole.admin, 'challans') => const ChallanPage(),
  (AppRole.finance || AppRole.admin, 'new-admission') =>
    const NewAdmissionPage(),
  (AppRole.finance || AppRole.admin, 'new-classes') => const NewClassesPage(),
  (AppRole.finance || AppRole.admin, 'class-fee-plan') =>
    const ClassFeePlanPage(),
  (AppRole.finance || AppRole.admin, 'student-fee-plan') =>
    const StudentFeePlanPage(),
  (AppRole.finance || AppRole.admin, 'scholarships') => const ScholarshipPage(),
  (AppRole.finance || AppRole.admin, 'scholarships-given') =>
    const ScholarshipsGivenPage(),
  (AppRole.finance || AppRole.admin, 'reports-complete') =>
    const CompleteFeeReportsPage(),
  (AppRole.finance || AppRole.admin, 'reports-yearly') =>
    const YearlyReportsPage(),
  _ => FeaturePlaceholder(title: item.label),
};