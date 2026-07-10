/// go_router configuration.
///
/// Routes are generated from [AppNav] (data-driven), and a single [redirect]
/// guard enforces auth + role scoping — defense in depth alongside Postgres RLS.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/feature_placeholder.dart';
import '../../features/attendance/presentation/pages/mark_attendance_page.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../../features/auth/presentation/pages/login_screen.dart';
import '../../features/auth/presentation/pages/welcome_screen.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/finance/presentation/pages/challan_page.dart';
import '../../features/finance/presentation/pages/finance_dashboard_page.dart';
import '../../features/notices/presentation/pages/notices_page.dart';
import '../../features/student/presentation/pages/student_dashboard_page.dart';
import '../../features/student/presentation/pages/student_fee_status_page.dart';
import '../../features/teacher/presentation/pages/teacher_dashboard_page.dart';
import '../../features/teachers/presentation/pages/staff_list_page.dart';
import '../../features/timetable/presentation/pages/timetable_page.dart';
import '../../features/school_setup/presentation/pages/sections_page.dart';
import '../../features/school_setup/presentation/pages/classes_page.dart';
import '../../features/school_setup/presentation/pages/school_profile_page.dart';
import '../../features/students/presentation/pages/students_page.dart';
import '../../features/students/presentation/pages/students_overview_page.dart';
import '../../features/subjects/presentation/screens/subjects_list_screen.dart';
import '../../features/subjects/presentation/screens/edit_subject_screen.dart';
import '../../features/subjects/presentation/screens/add_subject_screen.dart';
import '../../features/subjects/data/subject_model.dart';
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

      final base = AppNav.shellBase(user.role);
      // Signed in but on a public page or root → send to their dashboard.
      if (isPublic || loc == '/') return '$base/dashboard';
      // Block deep-linking into another role's shell.
      if (!loc.startsWith(base)) return '$base/dashboard';
      return null;
    },
    routes: [
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(
        path: '/login',
        builder: (_, state) =>
            LoginScreen(role: state.uri.queryParameters['role'] ?? ''),
      ),
      for (final role in _shellRoles) _shellRouteFor(ref, role),
    ],
  );
});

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
          builder: (context, state) => _pageFor(role, item),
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
    ],
  );
}

/// Resolves a (role, nav leaf) to its screen. Built pages are wired here;
/// everything else falls back to [FeaturePlaceholder] so the app is never blank.
Widget _pageFor(AppRole role, NavItem item) => switch ((role, item.path)) {
  // Admin (unowned surface, §4D) — generic skeleton dashboard for now.
  (AppRole.admin, 'dashboard') => const DashboardPage(),
  (AppRole.admin, 'school-profile') => const SchoolProfilePage(),
  (AppRole.admin, 'students') => const StudentsOverviewPage(),
  (AppRole.admin, 'sections') => const SectionsPage(),
  (AppRole.admin, 'classes') => const ClassesPage(),
  (AppRole.admin, 'subjects') => const SubjectsListScreen(),
  // Teachers/Staff management (Phase 1).
  (AppRole.admin, 'teachers') => const StaffListPage(),
  // Teacher (Saba).
  (AppRole.teacher, 'dashboard') => const TeacherDashboardPage(),
  (AppRole.teacher, 'attendance') => const MarkAttendancePage(),
  // Student (Ayesha).
  (AppRole.student, 'dashboard') => const StudentDashboardPage(),
  (AppRole.student, 'notices') => const NoticeBoardPage(),
  (AppRole.student, 'timetable') => const TimetablePage(),
  (AppRole.student, 'fees') => const StudentFeeStatusPage(),
  // Finance (Wayez).
  (AppRole.finance, 'dashboard') => const FinanceDashboardPage(),
  (AppRole.finance, 'challans') => const ChallanPage(),
  _ => FeaturePlaceholder(title: item.label),
};