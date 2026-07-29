/// Centralized constants — roles, statuses, and storage buckets.
///
/// Keeping these in one place is part of the anti-repetition mandate: string
/// literals for roles/statuses are never scattered across features.
library;

/// The four application roles (build_plan §1.1). The string values MUST match
/// the Postgres `user_role` enum and the `role` claim stamped onto the JWT.
///
/// The original 5-role scaffold (`vice_principal`, `parent`) was retired here;
/// `parent` is merged into `student` for this scope, and `finance` (accountant)
/// was added for the Finance module.
enum AppRole {
  admin('admin'),
  teacher('teacher'),
  student('student'),
  finance('finance');

  const AppRole(this.value);

  /// The wire value stored in Postgres / the JWT claim.
  final String value;

  static AppRole fromValue(String value) => AppRole.values.firstWhere(
    (r) => r.value == value,
    orElse: () => AppRole.student,
  );
}

/// Admission lifecycle states (see `students.admission_status`).
class AdmissionStatus {
  const AdmissionStatus._();
  static const pending = 'pending';
  static const approved = 'approved';
  static const rejected = 'rejected';
  static const transferred = 'transferred';
  static const graduated = 'graduated';
  static const expelled = 'expelled';
}

/// Daily attendance states (see `attendance.status`).
///
/// Four states, per the audit (§6) and plan §Phase 5 — Present / Absent / Late
/// / Leave. `late` was added to reach the documented 4-state model (the earlier
/// 3-state version was missing it).
class AttendanceStatus {
  const AttendanceStatus._();
  static const present = 'present';
  static const absent = 'absent';
  static const late = 'late';
  static const leave = 'leave';

  /// Every state, in the display order used by the marking selector.
  static const values = <String>[present, absent, late, leave];
}

/// Fee challan states (see `fee_challans.status`).
///
/// [partial] and [carriedOver] exist because a school counter takes part
/// payments: a challan can be half-settled, and an unpaid balance is rolled
/// onto the next month's bill rather than left as a second live demand for the
/// same rupees. The challan it was rolled into is the one that gets chased.
class FeeStatus {
  const FeeStatus._();
  static const pending = 'pending';
  static const partial = 'partial';
  static const paid = 'paid';
  static const overdue = 'overdue';
  static const carriedOver = 'carriedOver';
}

/// How a fee payment was tendered, for the receipt record.
class PaymentMethod {
  const PaymentMethod._();
  static const cash = 'cash';
  static const bank = 'bank';
  static const online = 'online';
  static const cheque = 'cheque';

  static const values = <String>[cash, bank, online, cheque];

  static String labelOf(String v) => switch (v) {
    cash => 'Cash',
    bank => 'Bank deposit',
    online => 'Online transfer',
    cheque => 'Cheque',
    _ => v,
  };
}

/// Scholarship approval states (see `scholarships.status`). The reference site
/// exposed only APPROVED / NOT APPROVED (audit §B.4); a real workflow needs a
/// distinct `pending` state before review, plus `rejected` as the terminal
/// decline (Part-E decision 3: reject is an explicit, confirmed action).
class ScholarshipStatus {
  const ScholarshipStatus._();
  static const pending = 'pending';
  static const approved = 'approved';
  static const rejected = 'rejected';
}

/// Staff employment states (see `staff.status`).
class StaffStatus {
  const StaffStatus._();
  static const active = 'active';
  static const left = 'left';
}

/// Admin-level portal access, separable from a staff member's `post`
/// (see `staff.privilege`).
class StaffPrivilege {
  const StaffPrivilege._();
  static const none = 'none';
  static const admin = 'admin';
  static const adminOfficer = 'admin_officer';
  static const vicePrincipal = 'vice_principal';
  static const schoolSoftwareAdministrator = 'school_software_administrator';
  static const hostelWarden = 'hostel_warden';

  /// Privileges that grant access to the administrator area. The server-side
  /// policy remains the authority once these accounts are provisioned there.
  static const administratorValues = <String>[
    admin,
    adminOfficer,
    vicePrincipal,
    schoolSoftwareAdministrator,
    hostelWarden,
  ];

  static String labelOf(String value) => switch (value) {
    admin => 'Administrator',
    adminOfficer => 'Admin Officer',
    vicePrincipal => 'Vice Principal',
    schoolSoftwareAdministrator => 'School Software Administrator',
    hostelWarden => 'Hostel Warden',
    _ => 'No administrator access',
  };
}

/// Curriculum tracks — used by the unified Exam entity and by
/// teacher-subject-class assignments (see `curriculum_type`).
class CurriculumType {
  const CurriculumType._();
  static const junior = 'junior';
  static const middle = 'middle';
  static const board = 'board';
  static const cambridge = 'cambridge';
}

/// Supabase Storage bucket names.
class StorageBuckets {
  const StorageBuckets._();
  static const avatars = 'avatars';
  static const reportCards = 'report-cards';
  static const documents = 'documents';
  static const challans = 'challans';
}

/// Table names — referenced by the generic data sources so table strings are
/// declared exactly once.
class Tables {
  const Tables._();
  static const schools = 'schools';
  static const profiles = 'profiles';
  static const sections = 'sections';
  static const classSections = 'class_sections';
  static const subjects = 'subjects';
  static const students = 'students';
  static const enrollments = 'enrollments';
  static const staff = 'staff';
  static const teacherAssignments = 'teacher_subject_assignments';
  static const attendance = 'attendance';
  static const exams = 'exams';
  static const results = 'results';
  static const reportCards = 'report_cards';
  static const feePlans = 'fee_plans';
  static const feeChallans = 'fee_challans';
  static const scholarships = 'scholarships';
  static const transportRoutes = 'transport_routes';
  static const notices = 'notices';
  static const messages = 'messages';
}
