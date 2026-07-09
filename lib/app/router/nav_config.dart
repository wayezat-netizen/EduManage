/// Single source of truth for navigation. Each role's sidebar AND its route
/// table are generated from these lists — adding a page means adding one
/// [NavItem], not writing new nav widgets or route boilerplate.
///
/// `path` is the go_router sub-path under the role shell (e.g. `/admin/students`).
library;

import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';

/// A leaf navigation entry → one page + one route.
class NavItem {
  const NavItem({
    required this.path,
    required this.label,
    required this.icon,
  });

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

/// The nav tree per role. Kept intentionally small for the skeleton; the team
/// fleshes each role out per the module breakdown (plan §7).
class AppNav {
  const AppNav._();

  static const admin = <NavEntry>[
    NavLeaf(NavItem(path: 'dashboard', label: 'Dashboard', icon: Icons.grid_view_rounded)),
    NavSection(NavGroup('School Setup', Icons.apartment_rounded, [
      NavItem(path: 'school-profile', label: 'School Profile', icon: Icons.business_rounded),
      NavItem(path: 'sections', label: 'Sections', icon: Icons.category_rounded),
      NavItem(path: 'classes', label: 'Classes', icon: Icons.class_rounded),
      NavItem(path: 'subjects', label: 'Subjects', icon: Icons.menu_book_rounded),
    ])),
    NavLeaf(NavItem(path: 'students', label: 'Students', icon: Icons.people_rounded)),
    NavLeaf(NavItem(path: 'teachers', label: 'Teachers', icon: Icons.badge_rounded)),
    NavLeaf(NavItem(path: 'attendance', label: 'Attendance', icon: Icons.event_available_rounded)),
    NavLeaf(NavItem(path: 'exams', label: 'Exams & Results', icon: Icons.assignment_rounded)),
    NavLeaf(NavItem(path: 'fees', label: 'Fees & Finance', icon: Icons.payments_rounded)),
    NavLeaf(NavItem(path: 'transport', label: 'Transport', icon: Icons.directions_bus_rounded)),
    NavLeaf(NavItem(path: 'notices', label: 'Notices', icon: Icons.campaign_rounded)),
    NavLeaf(NavItem(path: 'settings', label: 'Settings', icon: Icons.settings_rounded)),
  ];

  static const teacher = <NavEntry>[
    NavLeaf(NavItem(path: 'dashboard', label: 'Dashboard', icon: Icons.grid_view_rounded)),
    NavLeaf(NavItem(path: 'attendance', label: 'Mark Attendance', icon: Icons.event_available_rounded)),
    NavLeaf(NavItem(path: 'marks', label: 'Enter Marks', icon: Icons.assignment_rounded)),
    NavLeaf(NavItem(path: 'homework', label: 'Homework', icon: Icons.assignment_turned_in_rounded)),
    NavLeaf(NavItem(path: 'timetable', label: 'My Timetable', icon: Icons.schedule_rounded)),
    NavLeaf(NavItem(path: 'students', label: 'My Students', icon: Icons.people_rounded)),
    NavLeaf(NavItem(path: 'notices', label: 'Notices', icon: Icons.campaign_rounded)),
  ];

  /// Student surface (parent-view merged in) — build_plan §4A. All read-only.
  static const student = <NavEntry>[
    NavLeaf(NavItem(path: 'dashboard', label: 'My Dashboard', icon: Icons.grid_view_rounded)),
    NavLeaf(NavItem(path: 'notices', label: 'Notices', icon: Icons.campaign_rounded)),
    NavLeaf(NavItem(path: 'marks', label: 'Marks & Grades', icon: Icons.grade_rounded)),
    NavLeaf(NavItem(path: 'reportcard', label: 'Report Card', icon: Icons.description_rounded)),
    NavLeaf(NavItem(path: 'homework', label: 'Homework', icon: Icons.assignment_turned_in_rounded)),
    NavLeaf(NavItem(path: 'attendance', label: 'My Attendance', icon: Icons.event_available_rounded)),
    NavLeaf(NavItem(path: 'timetable', label: 'Timetable', icon: Icons.schedule_rounded)),
    NavLeaf(NavItem(path: 'fees', label: 'Fee Status', icon: Icons.payments_rounded)),
    NavLeaf(NavItem(path: 'contact', label: 'Contact Teacher', icon: Icons.chat_rounded)),
  ];

  /// Finance surface (accountant) — build_plan §4C.
  static const finance = <NavEntry>[
    NavLeaf(NavItem(path: 'dashboard', label: 'Dashboard', icon: Icons.grid_view_rounded)),
    NavLeaf(NavItem(path: 'new-admission', label: 'New Admission', icon: Icons.person_add_rounded)),
    NavLeaf(NavItem(path: 'new-classes', label: 'List of New Classes', icon: Icons.class_rounded)),
    NavSection(NavGroup('Fee Plans', Icons.request_quote_rounded, [
      NavItem(path: 'class-fee-plan', label: 'Class Fee Plan', icon: Icons.groups_rounded),
      NavItem(path: 'student-fee-plan', label: 'Student Fee Plan', icon: Icons.person_rounded),
      NavItem(path: 'challans', label: 'Challan', icon: Icons.receipt_long_rounded),
    ])),
    NavSection(NavGroup('Scholarships', Icons.school_rounded, [
      NavItem(path: 'scholarships', label: 'Scholarship', icon: Icons.volunteer_activism_rounded),
      NavItem(path: 'scholarships-given', label: 'Scholarships Given', icon: Icons.fact_check_rounded),
    ])),
    NavSection(NavGroup('Reports', Icons.summarize_rounded, [
      NavItem(path: 'reports-complete', label: 'Complete Fee Reports', icon: Icons.assessment_rounded),
      NavItem(path: 'reports-yearly', label: 'Yearly Reports', icon: Icons.calendar_month_rounded),
    ])),
    NavLeaf(NavItem(path: 'transport', label: 'Transport', icon: Icons.directions_bus_rounded)),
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
      .expand((e) => switch (e) {
            NavLeaf(:final item) => [item],
            NavSection(:final group) => group.items,
          })
      .toList();
}
