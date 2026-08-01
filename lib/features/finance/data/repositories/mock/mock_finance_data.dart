/// Seed data for the Phase-1 in-memory finance repositories. Replaced by real
/// Supabase queries in Phase 2 — nothing here ships to production.
///
/// SINGLE SOURCE OF TRUTH for students/classes: the finance directory is
/// *derived* from the shared attendance roster (`mock_attendance_data.dart`,
/// the canonical Phase-1 student set that the admin dashboard also reads), so a
/// student/class shown in Attendance, the Dashboard, and Finance is the SAME
/// record (`std-01..10` in the roster's `g-class-6/7/8`). Class ids and names
/// are looked up from the roster rather than repeated here — see the roster
/// lookups below. In Phase 2 all of these read the one `students` /
/// `class_sections` table, so this mirrors that contract now.
///
/// The fee/challan/scholarship seeds below reference only ids that
/// exist in that roster; the students/classes deliberately left WITHOUT a plan
/// are exactly the ones that surface in the New Admission / New Classes queues.
///
/// The three `demo-student-*` challans below match the demo-login students
/// seeded in mock_attendance_data.dart's class-1a roster (Ayesha Naeem, Wayez
/// Amir, Hafsa Eman — see mock_auth_repository.dart demoAccounts), so those
/// logins see their own named challans on the Fee Status page.
library;

import '../../../../../core/constants/app_constants.dart';
import '../../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../../domain/entities/fee_challan.dart';
import '../../../domain/entities/fee_plan.dart';
import '../../../domain/entities/finance_refs.dart';
import '../../../domain/entities/finance_report.dart';
import '../../../domain/entities/scholarship.dart';

const _schoolId = 'demo-school';

// ── Roster lookups ──────────────────────────────────────────────────────────
// The class a student sits in is READ from the shared roster rather than
// copied here. Hardcoded copies silently drifted when the classes were renamed
// to the real client data: challans still said "Grade 6 - A" while the Students
// module said "Class 6 (Girls)" for the same child, and the class fee plans
// pointed at `cls-6a`/`cls-7b`, which no longer exist — so those plans applied
// to nobody. Deriving keeps finance, attendance and students in agreement by
// construction, which is the contract stated at the top of this file.

/// The roster class id a student is enrolled in, or null if unknown.
String? rosterClassIdOf(String studentId) {
  for (final entry in roster.seedRosters().entries) {
    if (entry.value.any((s) => s.studentId == studentId)) return entry.key;
  }
  return null;
}

/// The roster's display name for a class id (e.g. `Class 6 (Girls)`).
String rosterClassName(String? classId) {
  if (classId == null) return '';
  for (final c in roster.seedClasses) {
    if (c.id == classId) return c.name;
  }
  return classId;
}

/// The class name a student's records should show — straight from the roster.
String rosterClassNameOf(String studentId) =>
    rosterClassName(rosterClassIdOf(studentId));

/// The roster's spelling of a student's name, falling back to [ifMissing] for
/// ids that are not on the roster (e.g. a not-yet-enrolled applicant).
String rosterStudentName(String studentId, String ifMissing) {
  for (final list in roster.seedRosters().values) {
    for (final s in list) {
      if (s.studentId == studentId) return s.studentName;
    }
  }
  return ifMissing;
}

/// A small, realistic set of challans across a few students/classes, mixing
/// paid / pending / overdue so the dashboard KPIs and status badges are
/// exercised.
List<FeeChallan> seedChallans() {
  final now = DateTime.now();
  DateTime daysFromNow(int d) => DateTime(now.year, now.month, now.day + d);

  const schoolId = 'demo-school';
  var seq = 0;
  FeeChallan make({
    required String studentId,
    required String studentName,
    required String title,
    required double amount,
    required int issueOffset,
    required int dueOffset,
    required String status,
    int? paidOffset,
  }) {
    seq++;
    return FeeChallan(
      id: 'chal-${seq.toString().padLeft(3, '0')}',
      schoolId: schoolId,
      studentId: studentId,
      // Name and class come from the roster, so a challan can never disagree
      // with the Students module about who this is or which class they sit in.
      studentName: rosterStudentName(studentId, studentName),
      className: rosterClassNameOf(studentId),
      title: title,
      amount: amount,
      issueDate: daysFromNow(issueOffset),
      dueDate: daysFromNow(dueOffset),
      status: status,
      paidDate: paidOffset == null ? null : daysFromNow(paidOffset),
      challanNo: 'CH-${seq.toString().padLeft(4, '0')}',
      installmentNumber: 1,
    );
  }

  return [
    make(
      studentId: 'std-01',
      studentName: 'Ayaan Khan',
      title: 'Tuition Fee — July',
      amount: 8500,
      issueOffset: -20,
      dueOffset: -5,
      status: FeeStatus.paid,
      paidOffset: -8,
    ),
    make(
      studentId: 'std-02',
      studentName: 'Fatima Noor',
      title: 'Tuition Fee — July',
      amount: 8500,
      issueOffset: -20,
      dueOffset: -5,
      status: FeeStatus.overdue,
    ),
    make(
      studentId: 'std-03',
      studentName: 'Hassan Raza',
      title: 'Tuition Fee — July',
      amount: 9200,
      issueOffset: -20,
      dueOffset: 6,
      status: FeeStatus.pending,
    ),
    make(
      studentId: 'std-04',
      studentName: 'Zainab Ali',
      title: 'Tuition Fee — July',
      amount: 9200,
      issueOffset: -20,
      dueOffset: -3,
      status: FeeStatus.paid,
      paidOffset: -4,
    ),
    make(
      studentId: 'std-05',
      studentName: 'Bilal Ahmed',
      title: 'Tuition Fee — July',
      amount: 10500,
      issueOffset: -20,
      dueOffset: -2,
      status: FeeStatus.overdue,
    ),
    make(
      studentId: 'std-02',
      studentName: 'Fatima Noor',
      title: 'Transport Fee — July',
      amount: 2500,
      issueOffset: -20,
      dueOffset: 8,
      status: FeeStatus.pending,
    ),
    make(
      studentId: 'std-06',
      studentName: 'Ibrahim Sheikh',
      title: 'Exam Fee — Mid Term',
      amount: 1500,
      issueOffset: -10,
      dueOffset: 10,
      status: FeeStatus.pending,
    ),
    make(
      studentId: 'std-01',
      studentName: 'Ayaan Khan',
      title: 'Transport Fee — July',
      amount: 2500,
      issueOffset: -20,
      dueOffset: -5,
      status: FeeStatus.paid,
      paidOffset: -6,
    ),
    // ── Demo-login students (Phase 1 only) — match roster ids in
    // mock_attendance_data.dart's class-1a ────────────────────────────────
    make(
      studentId: 'demo-student-ayeshanaeem',
      studentName: 'Ayesha Naeem',
      title: 'Tuition Fee — July',
      amount: 6000,
      issueOffset: -20,
      dueOffset: 5,
      status: FeeStatus.pending,
    ),
    make(
      studentId: 'demo-student-wayezamir',
      studentName: 'Wayez Amir',
      title: 'Tuition Fee — July',
      amount: 6000,
      issueOffset: -20,
      dueOffset: -3,
      status: FeeStatus.overdue,
    ),
    make(
      studentId: 'demo-student-hafsaeman',
      studentName: 'Hafsa Eman',
      title: 'Tuition Fee — July',
      amount: 6000,
      issueOffset: -20,
      dueOffset: -1,
      status: FeeStatus.paid,
      paidOffset: -2,
    ),
  ];
}

// ── Directory (classes + students) — derived from the shared roster ─────────
// Class `cls-8a` (Grade 8 - A) is intentionally left out of the class-plan seed,
// and students std-04..10 out of the student-plan seed, so they are exactly
// what surfaces in the New Classes / New Admission work queues.

/// The school's classes, projected from the canonical attendance roster.
List<ClassRef> seedFinanceClasses() => [
  for (final c in roster.seedClasses) ClassRef(id: c.id, name: c.name),
];

/// Every enrolled student, projected from the canonical attendance roster so
/// finance and attendance never disagree about who is in which class.
List<StudentRef> seedFinanceStudents() {
  final classNameById = {for (final c in roster.seedClasses) c.id: c.name};
  return [
    for (final entry in roster.seedRosters().entries)
      for (final s in entry.value)
        StudentRef(
          id: s.studentId,
          name: s.studentName,
          className: classNameById[entry.key] ?? entry.key,
        ),
  ];
}

// ── Fee plans ───────────────────────────────────────────────────────────────

/// Class-level default plans, keyed to the classes the seeded students are
/// actually in. The class holding std-05/06 is deliberately left without a plan
/// so it surfaces in the New Classes queue — that queue is defined as "roster
/// classes with no plan", so the omission has to be expressed against the real
/// roster ids, not against ids that no longer exist.
List<FeePlan> seedClassPlans() => [
  FeePlan(
    id: 'cfp-01',
    schoolId: _schoolId,
    scope: PlanScope.classPlan,
    classId: rosterClassIdOf('std-01'),
    className: rosterClassNameOf('std-01'),
    admission: 15000,
    annual: 12000,
    security: 5000,
    tuition: 8500,
    lab: 1500,
    sport: 1000,
    exam: 1500,
    other: 500,
    lateFee: 500,
    increaseFeePercent: 5,
  ),
  FeePlan(
    id: 'cfp-02',
    schoolId: _schoolId,
    scope: PlanScope.classPlan,
    classId: rosterClassIdOf('std-03'),
    className: rosterClassNameOf('std-03'),
    admission: 15000,
    annual: 13000,
    security: 5000,
    tuition: 9200,
    lab: 2000,
    sport: 1000,
    exam: 1500,
    other: 500,
    lateFee: 500,
    increaseFeePercent: 8,
  ),
];

/// Per-student override plans. std-04..10 are absent (New Admission queue).
List<FeePlan> seedStudentPlans() => [
  FeePlan(
    id: 'sfp-01',
    schoolId: _schoolId,
    scope: PlanScope.studentPlan,
    classId: rosterClassIdOf('std-01'),
    className: rosterClassNameOf('std-01'),
    studentId: 'std-01',
    studentName: rosterStudentName('std-01', 'Ayaan Khan'),
    admission: 15000,
    annual: 12000,
    security: 5000,
    tuition: 8500,
    lab: 1500,
    sport: 1000,
    exam: 1500,
    other: 500,
    lateFee: 500,
    installments: 12,
  ),
  FeePlan(
    id: 'sfp-02',
    schoolId: _schoolId,
    scope: PlanScope.studentPlan,
    classId: rosterClassIdOf('std-02'),
    className: rosterClassNameOf('std-02'),
    studentId: 'std-02',
    studentName: rosterStudentName('std-02', 'Fatima Noor'),
    admission: 15000,
    annual: 12000,
    security: 5000,
    tuition: 8500,
    lab: 1500,
    sport: 1000,
    exam: 1500,
    other: 500,
    lateFee: 500,
    installments: 10,
  ),
  FeePlan(
    id: 'sfp-03',
    schoolId: _schoolId,
    scope: PlanScope.studentPlan,
    classId: rosterClassIdOf('std-03'),
    className: rosterClassNameOf('std-03'),
    studentId: 'std-03',
    studentName: rosterStudentName('std-03', 'Hassan Raza'),
    admission: 15000,
    annual: 13000,
    security: 5000,
    tuition: 9200,
    lab: 2000,
    sport: 1000,
    exam: 1500,
    other: 500,
    lateFee: 500,
    installments: 12,
  ),
];

// ── Scholarships ────────────────────────────────────────────────────────────

List<Scholarship> seedScholarships() {
  final now = DateTime.now();
  DateTime daysAgo(int d) => DateTime(now.year, now.month, now.day - d);
  return [
    Scholarship(
      id: 'sch-01',
      schoolId: _schoolId,
      studentId: 'std-02',
      studentName: rosterStudentName('std-02', 'Fatima Noor'),
      className: rosterClassNameOf('std-02'),
      type: ScholarshipType.needBased,
      scope: ScholarshipScope.tuitionOnly,
      percentage: 25,
      status: ScholarshipStatus.pending,
      awardedDate: daysAgo(4),
    ),
    Scholarship(
      id: 'sch-02',
      schoolId: _schoolId,
      studentId: 'std-04',
      studentName: rosterStudentName('std-04', 'Zainab Ali'),
      className: rosterClassNameOf('std-04'),
      type: ScholarshipType.sibling,
      scope: ScholarshipScope.both,
      percentage: 15,
      status: ScholarshipStatus.approved,
      awardedDate: daysAgo(30),
    ),
    Scholarship(
      id: 'sch-03',
      schoolId: _schoolId,
      studentId: 'std-01',
      studentName: rosterStudentName('std-01', 'Ayaan Khan'),
      className: rosterClassNameOf('std-01'),
      type: ScholarshipType.meritBased,
      scope: ScholarshipScope.tuitionOnly,
      amount: 5000,
      status: ScholarshipStatus.pending,
      awardedDate: daysAgo(2),
    ),
    Scholarship(
      id: 'sch-04',
      schoolId: _schoolId,
      studentId: 'std-05',
      studentName: rosterStudentName('std-05', 'Bilal Ahmed'),
      className: rosterClassNameOf('std-05'),
      type: ScholarshipType.sportBased,
      scope: ScholarshipScope.admissionOnly,
      percentage: 50,
      status: ScholarshipStatus.approved,
      awardedDate: daysAgo(60),
    ),
  ];
}

// ── Yearly report rows ──────────────────────────────────────────────────────
// Phase-1 canned data. In Phase 2 this comes from grouping challans by the
// `academic_years` table (which doesn't exist yet), so it is mocked directly
// rather than derived from the single-term challan seed above.

List<YearlySummary> seedYearlySummaries() => const [
  YearlySummary(year: '2024–2025', expected: 4200000, collected: 3990000),
  YearlySummary(year: '2025–2026', expected: 4850000, collected: 3120000),
];