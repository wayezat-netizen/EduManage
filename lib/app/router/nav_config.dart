/// Single source of truth for navigation. Each role's sidebar AND its route
/// table are generated from these lists — adding a page means adding one
/// [NavItem], not writing new nav widgets or route boilerplate.
///
/// `path` is the go_router sub-path under the role shell (e.g. `/admin/students`).
///
/// The information architecture is designed **per role**, not inherited from
/// Admin with items hidden by a flag: Admin gets the full management structure;
/// Teacher and Student get lean, purpose-built menus scoped to what that role
/// actually does (build_plan §4A/§4B, audit role scoping). Shared routes/pages
/// are reused across roles where appropriate — only the menu shape differs.
library;

import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';

/// A leaf navigation entry → one page + one route.
class NavItem {
  const NavItem({required this.path, required this.label, required this.icon});

  final String path;
  final String label;
  final IconData icon;
}

/// A collapsible group of [NavItem]s in the sidebar (e.g. "School Setup").
class NavGroup {
  const NavGroup(this.label, this.icon, this.items);
  final String label;
  final IconData icon;
  final List<NavItem> items;
}

/// A section either renders as a single item or an expandable group.
sealed class NavEntry {
  const NavEntry();
}

class NavLeaf extends NavEntry {
  const NavLeaf(this.item);
  final NavItem item;
}

class NavSection extends NavEntry {
  const NavSection(this.group);
  final NavGroup group;
}

/// A non-interactive category divider in the sidebar (e.g. `MANAGEMENT`).
/// Purely visual — it owns no route and is skipped by [AppNav.leavesFor].
class NavHeading extends NavEntry {
  const NavHeading(this.label);
  final String label;
}

class AppNav {
  const AppNav._();

  // ── Shared item lists (defined once, composed into role menus) ───────────
  // Finance items are reused by both the Admin "Fees & Finance" section and the
  // Finance role's own sidebar, so there is exactly one definition of each.

  static const _financeQueueItems = <NavItem>[
    NavItem(
      path: 'new-admission',
      label: 'New Admission',
      icon: Icons.person_add_rounded,
    ),
    NavItem(
      path: 'new-classes',
      label: 'List of New Classes',
      icon: Icons.class_rounded,
    ),
  ];

  static const _feePlanItems = <NavItem>[
    NavItem(
      path: 'class-fee-plan',
      label: 'Class Fee Plan',
      icon: Icons.groups_rounded,
    ),
    NavItem(
      path: 'student-fee-plan',
      label: 'Student Fee Plan',
      icon: Icons.person_rounded,
    ),
    NavItem(
      path: 'challans',
      label: 'Challan',
      icon: Icons.receipt_long_rounded,
    ),
    NavItem(
      path: 'fee-verification',
      label: 'Payment Verification',
      icon: Icons.fact_check_rounded,
    ),
  ];

  static const _scholarshipItems = <NavItem>[
    NavItem(
      path: 'scholarships',
      label: 'Student Scholarship Plan',
      icon: Icons.volunteer_activism_rounded,
    ),
    NavItem(
      path: 'scholarships-given',
      label: 'Scholarship Awarded Students',
      icon: Icons.fact_check_rounded,
    ),
  ];

  static const _financeReportItems = <NavItem>[
    NavItem(
      path: 'reports-complete',
      label: 'Complete Fee Reports',
      icon: Icons.assessment_rounded,
    ),
    NavItem(
      path: 'reports-yearly',
      label: 'Yearly Reports',
      icon: Icons.calendar_month_rounded,
    ),
  ];

  // The four Examination systems (audit Part A.4). Each is a separate nav
  // section over the same three shared screens, distinguished by a path prefix
  // that maps to a `curriculum_type` in the router.
  // Each curriculum section now carries its audit-specific leaves (§B.3/§B.8)
  // on top of the shared Examination/Marks/Results spine. Annual Result reuses
  // one shared page per curriculum.
  static const _examSections = <NavEntry>[
    NavSection(
      NavGroup('Junior', Icons.looks_one_rounded, [
        NavItem(
          path: 'junior-exams',
          label: 'Examination',
          icon: Icons.assignment_rounded,
        ),
        NavItem(
          path: 'junior-marks',
          label: 'Marks Entry',
          icon: Icons.edit_note_rounded,
        ),
        NavItem(
          path: 'junior-results',
          label: 'Results',
          icon: Icons.grade_rounded,
        ),
        NavItem(
          path: 'junior-performance',
          label: 'My Performance Duration',
          icon: Icons.insights_rounded,
        ),
        NavItem(
          path: 'junior-add-point',
          label: 'Add Point',
          icon: Icons.add_task_rounded,
        ),
        NavItem(
          path: 'junior-point-system',
          label: 'Point System',
          icon: Icons.stars_rounded,
        ),
        NavItem(
          path: 'junior-extra-classes',
          label: 'Extra Classes',
          icon: Icons.co_present_rounded,
        ),
        NavItem(
          path: 'junior-syllabus',
          label: 'Syllabus',
          icon: Icons.menu_book_rounded,
        ),
        NavItem(
          path: 'junior-annual',
          label: 'Annual Result',
          icon: Icons.emoji_events_rounded,
        ),
        NavItem(
          path: 'junior-performance-report',
          label: 'Performance Report',
          icon: Icons.table_chart_rounded,
        ),
      ]),
    ),
    NavSection(
      NavGroup('Middle', Icons.looks_two_rounded, [
        NavItem(
          path: 'middle-exams',
          label: 'Examination',
          icon: Icons.assignment_rounded,
        ),
        NavItem(
          path: 'middle-marks',
          label: 'Marks Entry',
          icon: Icons.edit_note_rounded,
        ),
        NavItem(
          path: 'middle-results',
          label: 'Results',
          icon: Icons.grade_rounded,
        ),
        NavItem(
          path: 'middle-add-point',
          label: 'Add Point',
          icon: Icons.add_task_rounded,
        ),
        NavItem(
          path: 'middle-performance',
          label: 'My Performance Duration',
          icon: Icons.insights_rounded,
        ),
        NavItem(
          path: 'middle-point-system',
          label: 'Point System',
          icon: Icons.stars_rounded,
        ),
        NavItem(
          path: 'middle-extra-classes',
          label: 'Extra Classes',
          icon: Icons.co_present_rounded,
        ),
        NavItem(
          path: 'middle-syllabus',
          label: 'Syllabus',
          icon: Icons.menu_book_rounded,
        ),
        NavItem(
          path: 'middle-annual',
          label: 'Annual Result',
          icon: Icons.emoji_events_rounded,
        ),
        NavItem(
          path: 'middle-performance-report',
          label: 'Performance Report',
          icon: Icons.table_chart_rounded,
        ),
      ]),
    ),
    NavSection(
      NavGroup('Board', Icons.workspace_premium_rounded, [
        NavItem(
          path: 'board-exams',
          label: 'Examination',
          icon: Icons.assignment_rounded,
        ),
        NavItem(
          path: 'board-add-exam',
          label: 'Add Board Exam',
          icon: Icons.post_add_rounded,
        ),
        NavItem(
          path: 'board-groups',
          label: 'Board Groups',
          icon: Icons.workspaces_rounded,
        ),
        NavItem(
          path: 'board-subjects',
          label: 'Board Subjects',
          icon: Icons.menu_book_rounded,
        ),
        NavItem(
          path: 'board-registry',
          label: 'Student Registry',
          icon: Icons.app_registration_rounded,
        ),
        NavItem(
          path: 'board-marks',
          label: 'Student Result Entry',
          icon: Icons.edit_note_rounded,
        ),
        NavItem(
          path: 'board-results',
          label: 'Student Results',
          icon: Icons.grade_rounded,
        ),
        NavItem(
          path: 'board-add-point',
          label: 'Add Point',
          icon: Icons.add_task_rounded,
        ),
        NavItem(
          path: 'board-performance',
          label: 'My Performance Duration',
          icon: Icons.insights_rounded,
        ),
        NavItem(
          path: 'board-point-system',
          label: 'Point System',
          icon: Icons.stars_rounded,
        ),
        NavItem(
          path: 'board-extra-classes',
          label: 'Extra Classes',
          icon: Icons.co_present_rounded,
        ),
        NavItem(
          path: 'board-syllabus',
          label: 'Syllabus',
          icon: Icons.menu_book_rounded,
        ),
        NavItem(
          path: 'board-annual',
          label: 'Annual Result',
          icon: Icons.emoji_events_rounded,
        ),
        NavItem(
          path: 'board-performance-report',
          label: 'Performance Report',
          icon: Icons.table_chart_rounded,
        ),
      ]),
    ),
    NavSection(
      NavGroup('Cambridge', Icons.public_rounded, [
        NavItem(
          path: 'cambridge-exams',
          label: 'Examination',
          icon: Icons.assignment_rounded,
        ),
        NavItem(
          path: 'cambridge-start',
          label: 'Start Cambridge Exam',
          icon: Icons.play_circle_outline_rounded,
        ),
        NavItem(
          path: 'cambridge-marks',
          label: 'Marks Entry',
          icon: Icons.edit_note_rounded,
        ),
        NavItem(
          path: 'cambridge-add-students',
          label: 'Add Students',
          icon: Icons.person_add_rounded,
        ),
        NavItem(
          path: 'cambridge-subjects',
          label: 'Subjects',
          icon: Icons.menu_book_rounded,
        ),
        NavItem(
          path: 'cambridge-results',
          label: 'Results',
          icon: Icons.grade_rounded,
        ),
        NavItem(
          path: 'cambridge-add-point',
          label: 'Add Point',
          icon: Icons.add_task_rounded,
        ),
        NavItem(
          path: 'cambridge-performance',
          label: 'My Performance Duration',
          icon: Icons.insights_rounded,
        ),
        NavItem(
          path: 'cambridge-point-system',
          label: 'Point System',
          icon: Icons.stars_rounded,
        ),
        NavItem(
          path: 'cambridge-extra-classes',
          label: 'Extra Classes',
          icon: Icons.co_present_rounded,
        ),
        NavItem(
          path: 'cambridge-syllabus',
          label: 'Syllabus',
          icon: Icons.menu_book_rounded,
        ),
        NavItem(
          path: 'cambridge-annual',
          label: 'Annual Result',
          icon: Icons.emoji_events_rounded,
        ),
        NavItem(
          path: 'cambridge-performance-report',
          label: 'Performance Report',
          icon: Icons.table_chart_rounded,
        ),
      ]),
    ),
  ];

  // ── ADMIN ────────────────────────────────────────────────────────────────
  // Full management IA. Grouping verified item-by-item against the audit's
  // actual sidebar (§2, §3, §4, §5, §6, §7), then organized for a first-time
  // user rather than mirroring the reference site's fragmentation.
  static const admin = <NavEntry>[
    NavLeaf(
      NavItem(
        path: 'dashboard',
        label: 'Dashboard',
        icon: Icons.grid_view_rounded,
      ),
    ),

    // Category dividers below mirror the design reference's sidebar: four
    // labelled bands (Management · Academics · Finance · Communication) so a
    // long admin menu stays scannable. Headings are visual only.
    NavHeading('Management'),

    // School Setup — audit §2 ("Sidebar → School: Sections, Classes, Subjects,
    // Terms, Academic Year") + §4.1 (Terms/Academic Year live under School, NOT
    // under Examination). Subject catalogues for every curriculum track
    // (incl. Board/Cambridge subjects) belong here, tagged by curriculum_type.
    NavSection(
      NavGroup('School Setup', Icons.apartment_rounded, [
        NavItem(
          path: 'school-profile',
          label: 'School Profile',
          icon: Icons.business_rounded,
        ),
        NavItem(
          path: 'sections',
          label: 'Sections',
          icon: Icons.category_rounded,
        ),
        NavItem(path: 'classes', label: 'Classes', icon: Icons.class_rounded),
        NavItem(
          path: 'subjects',
          label: 'Subjects',
          icon: Icons.menu_book_rounded,
        ),
        NavItem(
          path: 'academic-year',
          label: 'Academic Year',
          icon: Icons.calendar_today_rounded,
        ),
        NavItem(path: 'terms', label: 'Terms', icon: Icons.date_range_rounded),
        NavItem(
          path: 'departments',
          label: 'Levels',
          icon: Icons.account_tree_rounded,
        ),
        NavItem(
          path: 'posts',
          label: 'Posts',
          icon: Icons.work_outline_rounded,
        ),
      ]),
    ),

    // Staff — audit §2 exact list: "Dash Board, Teachers, Add New Teacher,
    // Transferred(IN), Transferred(OUT), Staff Vacated, Staff (non-teaching),
    // Add New Staff". Teacher vs non-teaching are filtered views of one Staff
    // entity (plan §2: extensible `post`, not 4 hardcoded roles).
    NavSection(
      NavGroup('Staff', Icons.badge_rounded, [
        NavItem(
          path: 'staff-dashboard',
          label: 'Staff Dashboard',
          icon: Icons.dashboard_rounded,
        ),
        NavItem(
          path: 'teachers',
          label: 'Teachers',
          icon: Icons.people_alt_rounded,
        ),
        NavItem(
          path: 'add-new-teacher',
          label: 'Add New Teacher',
          icon: Icons.person_add_alt_1_rounded,
        ),
        NavItem(
          path: 'staff-non-teaching',
          label: 'Staff (Non-Teaching)',
          icon: Icons.groups_rounded,
        ),
        NavItem(
          path: 'add-new-staff',
          label: 'Add New Staff',
          icon: Icons.person_add_rounded,
        ),
        NavItem(
          path: 'staff-transferred-in',
          label: 'Transferred (In)',
          icon: Icons.login_rounded,
        ),
        NavItem(
          path: 'staff-transferred-out',
          label: 'Transferred (Out)',
          icon: Icons.logout_rounded,
        ),
        NavItem(
          path: 'staff-vacated',
          label: 'Staff Vacated',
          icon: Icons.person_off_rounded,
        ),
      ]),
    ),

    // Administrator — audit §2: "Sidebar → Administrator: Administrator, Add
    // Administrator". A login/privilege layer derived from Staff records, kept
    // as its own section exactly as the reference site does.
    NavSection(
      NavGroup('Administrator', Icons.admin_panel_settings_rounded, [
        NavItem(
          path: 'administrator',
          label: 'Administrator',
          icon: Icons.shield_rounded,
        ),
        NavItem(
          path: 'add-administrator',
          label: 'Add Administrator',
          icon: Icons.add_moderator_rounded,
        ),
      ]),
    ),

    // Students — audit §3 exact list, all flat siblings under Students (the
    // reference site does NOT split these into further sub-parents):
    // "Students, Change Password, Transferred(IN), Old Student Registration,
    // Registration, Admission, Add Student Fee, Rejected, Expelled/Left,
    // Graduated, Transferred(OUT), Freezed". NOTE: "Add Student Fee" here is a
    // per-student fee action that lives under Students in the reference site —
    // distinct from Finance's "Student Fee Plan" (both confirmed to exist as
    // separate sidebar entries in different sections, audit §3 vs §5).
    NavSection(
      NavGroup('Students', Icons.people_rounded, [
        NavItem(
          path: 'students',
          label: 'Student By Sections/Classes',
          icon: Icons.people_rounded,
        ),
        NavItem(
          path: 'family-directory',
          label: 'Family & Sibling Search',
          icon: Icons.account_tree_rounded,
        ),
        NavItem(
          path: 'registration',
          label: 'Registration',
          icon: Icons.how_to_reg_rounded,
        ),
        NavItem(
          path: 'admission',
          label: 'Admission',
          icon: Icons.assignment_turned_in_rounded,
        ),
        NavItem(
          path: 'add-student-fee',
          label: 'Add Student Fee',
          icon: Icons.payments_rounded,
        ),
        NavItem(
          path: 'change-password',
          label: 'Change Password',
          icon: Icons.password_rounded,
        ),
        NavItem(
          path: 'old-student-registration',
          label: 'Old Student Registration',
          icon: Icons.history_edu_rounded,
        ),
        NavItem(
          path: 'rejected',
          label: 'Rejected',
          icon: Icons.cancel_rounded,
        ),
        NavItem(
          path: 'expelled-left',
          label: 'Expelled / Left',
          icon: Icons.remove_circle_outline_rounded,
        ),
        NavItem(
          path: 'graduated',
          label: 'Graduated',
          icon: Icons.school_rounded,
        ),
        NavItem(path: 'freezed', label: 'Freezed', icon: Icons.ac_unit_rounded),
        NavItem(
          path: 'students-transferred-in',
          label: 'Transferred (In)',
          icon: Icons.login_rounded,
        ),
        NavItem(
          path: 'students-transferred-out',
          label: 'Transferred (Out)',
          icon: Icons.logout_rounded,
        ),
      ]),
    ),

    NavHeading('Academics'),

    // Attendance — audit §6: "Attendance (report builder), Attendance
    // (Marking), Edit Attendance, Holidays". The reference site has two sidebar
    // items both literally labelled "Attendance"; disambiguated here via the
    // audit's own parentheticals.
    NavSection(
      NavGroup('Attendance', Icons.event_available_rounded, [
        NavItem(
          path: 'attendance-marking',
          label: 'Mark Attendance',
          icon: Icons.checklist_rounded,
        ),
        NavItem(
          path: 'edit-attendance',
          label: 'Edit Attendance',
          icon: Icons.edit_calendar_rounded,
        ),
        NavItem(
          path: 'attendance-reports',
          label: 'Attendance Reports',
          icon: Icons.summarize_rounded,
        ),
        NavItem(
          path: 'holidays',
          label: 'Holidays',
          icon: Icons.beach_access_rounded,
        ),
      ]),
    ),

    // Examination — replicated as FOUR separate curriculum systems, exactly per
    // the audit's LOCKED decision (Part A.4): Junior / Middle / Board /
    // Cambridge. Backed by ONE shared exam engine (a `curriculum_type`
    // discriminator on Exam/Result), so the four nav faces reuse the same
    // Examination / Marks Entry / Results screens parameterised by curriculum
    // (build_plan §4D "one engine, four rule-sets"). Core spine first; per-
    // system specifics (Junior points/syllabus, Middle success/fail, Board
    // groups/registry/subjects, Cambridge subjects/students) come later.
    // Report Card + Promotion are cross-curriculum, built once as shared leaves.
    ..._examSections,
    NavLeaf(
      NavItem(
        path: 'report-card',
        label: 'Report Card',
        icon: Icons.description_rounded,
      ),
    ),
    NavLeaf(
      NavItem(
        path: 'promotion',
        label: 'Promotion',
        icon: Icons.trending_up_rounded,
      ),
    ),
    NavLeaf(
      NavItem(
        path: 'exam-assessments',
        label: 'Exam Assessments',
        icon: Icons.assignment_rounded,
      ),
    ),
    NavLeaf(
      NavItem(
        path: 'class-performance',
        label: 'Monthly Class Performance',
        icon: Icons.table_chart_rounded,
      ),
    ),
    // The paper Class Management Report the subject teachers fill in monthly.
    NavLeaf(
      NavItem(
        path: 'cmr',
        label: 'Class Management Report',
        icon: Icons.fact_check_rounded,
      ),
    ),
    NavLeaf(
      NavItem(
        path: 'assessment-weightages',
        label: 'Assessment Weightages',
        icon: Icons.percent_rounded,
      ),
    ),

    NavHeading('Finance'),

    // Fees & Finance — audit §5 (Finance + Finance Reports). Admin has full
    // access, so the whole finance surface is exposed here as one collapsible
    // section, reusing the shared finance item lists.
    NavSection(
      NavGroup('Fees & Finance', Icons.payments_rounded, [
        ..._financeQueueItems,
        ..._feePlanItems,
        ..._scholarshipItems,
        ..._financeReportItems,
      ]),
    ),

    NavHeading('Communication'),

    // Notice Board — audit §7: "Notice, Saved Notice, Add Notice, Student
    // Notice" (one-way broadcast).
    NavSection(
      NavGroup('Notice Board', Icons.campaign_rounded, [
        NavItem(
          path: 'notice',
          label: 'Notice',
          icon: Icons.notifications_rounded,
        ),
        NavItem(
          path: 'saved-notice',
          label: 'Saved Notice',
          icon: Icons.bookmark_rounded,
        ),
        NavItem(
          path: 'add-notice',
          label: 'Add Notice',
          icon: Icons.add_alert_rounded,
        ),
        NavItem(
          path: 'student-notice',
          label: 'Student Notice',
          icon: Icons.person_pin_rounded,
        ),
      ]),
    ),

    // SMS — audit §7: "Send SMS to Student, Send SMS to Teacher, Send SMS to
    // Staff, View SMS". Kept separate from Notice Board per the reference
    // site's own sidebar split.
    NavSection(
      NavGroup('SMS', Icons.sms_rounded, [
        NavItem(
          path: 'sms-to-student',
          label: 'Send SMS to Student',
          icon: Icons.send_rounded,
        ),
        NavItem(
          path: 'sms-to-teacher',
          label: 'Send SMS to Teacher',
          icon: Icons.send_rounded,
        ),
        NavItem(
          path: 'sms-to-staff',
          label: 'Send SMS to Staff',
          icon: Icons.send_rounded,
        ),
        NavItem(
          path: 'view-sms',
          label: 'View SMS',
          icon: Icons.visibility_rounded,
        ),
      ]),
    ),

    // Messages — Phase 4: real two-way in-app messaging with teachers (the
    // Notice Board/SMS above stay one-way broadcast; this is the new
    // conversational channel, mirroring Teacher's own "Messages" leaf).
    NavLeaf(
      NavItem(
        path: 'messages',
        label: 'Teacher Messages',
        icon: Icons.forum_rounded,
      ),
    ),

    NavHeading('System'),

    NavLeaf(_settings),
  ];

  // ── TEACHER ────────────────────────────────────────────────────────────────
  // Purpose-built and deliberately lean — a teacher only sees what they act on
  // (build_plan §4B: Mark Attendance is the flagship). No admin management
  // surface, no finance, no school setup. Kept flat for fast access.
  static const teacher = <NavEntry>[
    NavLeaf(
      NavItem(
        path: 'dashboard',
        label: 'Dashboard',
        icon: Icons.grid_view_rounded,
      ),
    ),
    NavLeaf(
      NavItem(
        path: 'pay',
        label: 'Salary & Career',
        icon: Icons.payments_rounded,
      ),
    ),
    NavLeaf(
      NavItem(
        path: 'attendance',
        label: 'Mark Attendance',
        icon: Icons.event_available_rounded,
      ),
    ),
    NavLeaf(
      NavItem(
        path: 'marks',
        label: 'Enter Marks',
        icon: Icons.assignment_rounded,
      ),
    ),
    NavLeaf(
      NavItem(
        path: 'homework',
        label: 'Homework',
        icon: Icons.assignment_turned_in_rounded,
      ),
    ),
    NavLeaf(
      NavItem(
        path: 'assessments',
        label: 'Quizzes & Assignments',
        icon: Icons.quiz_rounded,
      ),
    ),
    // NEW: teacher-side review/grade screen for student test submissions.
    NavLeaf(
      NavItem(
        path: 'test-review',
        label: 'Test Submissions',
        icon: Icons.fact_check_rounded,
      ),
    ),
    // Phase 4: two-way messaging with students (per class) and the admin
    // front office — replaces the old one-way "Contact" convention entirely.
    NavLeaf(
      NavItem(path: 'messages', label: 'Messages', icon: Icons.chat_rounded),
    ),
    NavLeaf(
      NavItem(
        path: 'timetable',
        label: 'My Timetable',
        icon: Icons.schedule_rounded,
      ),
    ),
    NavLeaf(
      NavItem(path: 'classes', label: 'My Classes', icon: Icons.class_rounded),
    ),
    NavLeaf(
      NavItem(
        path: 'students',
        label: 'My Students',
        icon: Icons.people_rounded,
      ),
    ),
    NavLeaf(
      NavItem(
        path: 'remarks',
        label: 'Teacher Remarks',
        icon: Icons.rate_review_rounded,
      ),
    ),
    // Teachers own the CMR — it is their monthly sheet.
    NavLeaf(
      NavItem(
        path: 'cmr',
        label: 'Class Management Report',
        icon: Icons.fact_check_rounded,
      ),
    ),
    NavLeaf(
      NavItem(path: 'notices', label: 'Notices', icon: Icons.campaign_rounded),
    ),
    // Settings is a shared, all-roles page (theme switch + account), but only
    // Admin used to carry the leaf — and routes are generated from these lists,
    // so it was unreachable for everyone else.
    NavLeaf(_settings),
  ];

  /// The shared Settings leaf. One definition, reused by every role's menu.
  static const _settings = NavItem(
    path: 'settings',
    label: 'Settings',
    icon: Icons.settings_rounded,
  );

  // ── STUDENT ──────────────────────────────────────────────────────────────
  // Student surface (parent-view merged in) — build_plan §4A. All read-only,
  // scoped to the student's own record. Academic views are grouped; everything
  // else is a direct leaf. No management/admin items ever appear here.
  static const student = <NavEntry>[
    NavLeaf(
      NavItem(
        path: 'dashboard',
        label: 'My Dashboard',
        icon: Icons.grid_view_rounded,
      ),
    ),
    NavSection(
      NavGroup('Academics', Icons.school_rounded, [
        NavItem(
          path: 'marks',
          label: 'Marks & Grades',
          icon: Icons.grade_rounded,
        ),
        NavItem(
          path: 'reportcard',
          label: 'Report Card',
          icon: Icons.description_rounded,
        ),
        NavItem(
          path: 'performance',
          label: 'My Performance',
          icon: Icons.insights_rounded,
        ),
        NavItem(
          path: 'homework',
          label: 'Homework',
          icon: Icons.assignment_turned_in_rounded,
        ),
        // NEW: student-side quiz/assignment file submission screen.
        NavItem(
          path: 'submit-test',
          label: 'Submit a Test',
          icon: Icons.upload_file_rounded,
        ),
      ]),
    ),
    NavLeaf(
      NavItem(
        path: 'attendance',
        label: 'My Attendance',
        icon: Icons.event_available_rounded,
      ),
    ),
    NavLeaf(
      NavItem(
        path: 'timetable',
        label: 'Timetable',
        icon: Icons.schedule_rounded,
      ),
    ),
    NavLeaf(
      NavItem(path: 'fees', label: 'Fee Status', icon: Icons.payments_rounded),
    ),
    NavLeaf(
      NavItem(path: 'notices', label: 'Notices', icon: Icons.campaign_rounded),
    ),
    // Phase 4: now backed by real two-way messaging (see
    // notices/presentation/pages/simple_pages.dart → ContactTeacherPage).
    NavLeaf(
      NavItem(
        path: 'contact',
        label: 'Contact Teacher',
        icon: Icons.chat_rounded,
      ),
    ),
    NavLeaf(_settings),
  ];

  // ── FINANCE (accountant) — build_plan §4C ────────────────────────────────
  // Purpose-built finance IA, reusing the shared finance item lists.
  static const finance = <NavEntry>[
    NavLeaf(
      NavItem(
        path: 'dashboard',
        label: 'Dashboard',
        icon: Icons.grid_view_rounded,
      ),
    ),
    NavLeaf(
      NavItem(
        path: 'new-admission',
        label: 'New Admission',
        icon: Icons.person_add_rounded,
      ),
    ),
    NavLeaf(
      NavItem(
        path: 'new-classes',
        label: 'List of New Classes',
        icon: Icons.class_rounded,
      ),
    ),
    NavSection(
      NavGroup('Fee Plans', Icons.request_quote_rounded, _feePlanItems),
    ),
    NavSection(
      NavGroup('Scholarships', Icons.school_rounded, _scholarshipItems),
    ),
    NavSection(
      NavGroup('Reports', Icons.summarize_rounded, _financeReportItems),
    ),
    NavLeaf(_settings),
  ];

  /// The nav tree for a role.
  static List<NavEntry> forRole(AppRole role) => switch (role) {
    AppRole.admin => admin,
    AppRole.teacher => teacher,
    AppRole.student => student,
    AppRole.finance => finance,
  };

  /// The base path segment for a role's shell (e.g. `/admin`).
  static String shellBase(AppRole role) => switch (role) {
    AppRole.admin => '/admin',
    AppRole.teacher => '/teacher',
    AppRole.student => '/student',
    AppRole.finance => '/finance',
  };

  /// Flattened leaf items (used to build the route table).
  static List<NavItem> leavesFor(AppRole role) => forRole(role)
      .expand(
        (e) => switch (e) {
          NavLeaf(:final item) => [item],
          NavSection(:final group) => group.items,
          NavHeading() => const <NavItem>[],
        },
      )
      .toList();
}