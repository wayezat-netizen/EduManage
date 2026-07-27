/// Seed data for the Phase-1 in-memory finance repositories. Replaced by real
/// Supabase queries in Phase 2 — nothing here ships to production.
///
/// SINGLE SOURCE OF TRUTH for students/classes: the finance directory is
/// *derived* from the shared attendance roster (`mock_attendance_data.dart`,
/// the canonical Phase-1 student set that the admin dashboard also reads), so a
/// student/class shown in Attendance, the Dashboard, and Finance is the SAME
/// record (`cls-6a/7b/8a`, `std-01..10`). In Phase 2 all of these read the one
/// `students` / `class_sections` table, so this mirrors that contract now.
///
/// The fee/challan/scholarship/transport seeds below reference only ids that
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
import '../../../domain/entities/transport_route.dart';

const _schoolId = 'demo-school';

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
    required String className,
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
      studentName: studentName,
      className: className,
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
      className: 'Grade 6 - A',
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
      className: 'Grade 6 - A',
      title: 'Tuition Fee — July',
      amount: 8500,
      issueOffset: -20,
      dueOffset: -5,
      status: FeeStatus.overdue,
    ),
    make(
      studentId: 'std-03',
      studentName: 'Hassan Raza',
      className: 'Grade 7 - B',
      title: 'Tuition Fee — July',
      amount: 9200,
      issueOffset: -20,
      dueOffset: 6,
      status: FeeStatus.pending,
    ),
    make(
      studentId: 'std-04',
      studentName: 'Zainab Ali',
      className: 'Grade 7 - B',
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
      className: 'Grade 8 - A',
      title: 'Tuition Fee — July',
      amount: 10500,
      issueOffset: -20,
      dueOffset: -2,
      status: FeeStatus.overdue,
    ),
    make(
      studentId: 'std-02',
      studentName: 'Fatima Noor',
      className: 'Grade 6 - A',
      title: 'Transport Fee — July',
      amount: 2500,
      issueOffset: -20,
      dueOffset: 8,
      status: FeeStatus.pending,
    ),
    make(
      studentId: 'std-06',
      studentName: 'Ibrahim Sheikh',
      className: 'Grade 8 - A',
      title: 'Exam Fee — Mid Term',
      amount: 1500,
      issueOffset: -10,
      dueOffset: 10,
      status: FeeStatus.pending,
    ),
    make(
      studentId: 'std-01',
      studentName: 'Ayaan Khan',
      className: 'Grade 6 - A',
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
      className: 'Class 1 - A',
      title: 'Tuition Fee — July',
      amount: 6000,
      issueOffset: -20,
      dueOffset: 5,
      status: FeeStatus.pending,
    ),
    make(
      studentId: 'demo-student-wayezamir',
      studentName: 'Wayez Amir',
      className: 'Class 1 - A',
      title: 'Tuition Fee — July',
      amount: 6000,
      issueOffset: -20,
      dueOffset: -3,
      status: FeeStatus.overdue,
    ),
    make(
      studentId: 'demo-student-hafsaeman',
      studentName: 'Hafsa Eman',
      className: 'Class 1 - A',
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

/// Class-level default plans. `cls-8a` (Grade 8 - A) is deliberately absent so
/// it surfaces in the New Classes queue. Class ids match the shared roster.
List<FeePlan> seedClassPlans() => const [
  FeePlan(
    id: 'cfp-01',
    schoolId: _schoolId,
    scope: PlanScope.classPlan,
    classId: 'cls-6a',
    className: 'Grade 6 - A',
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
    classId: 'cls-7b',
    className: 'Grade 7 - B',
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
List<FeePlan> seedStudentPlans() => const [
  FeePlan(
    id: 'sfp-01',
    schoolId: _schoolId,
    scope: PlanScope.studentPlan,
    classId: 'cls-6a',
    className: 'Grade 6 - A',
    studentId: 'std-01',
    studentName: 'Ayaan Khan',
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
    classId: 'cls-6a',
    className: 'Grade 6 - A',
    studentId: 'std-02',
    studentName: 'Fatima Noor',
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
    classId: 'cls-7b',
    className: 'Grade 7 - B',
    studentId: 'std-03',
    studentName: 'Hassan Raza',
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
      studentName: 'Fatima Noor',
      className: 'Grade 6 - A',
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
      studentName: 'Zainab Ali',
      className: 'Grade 7 - B',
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
      studentName: 'Ayaan Khan',
      className: 'Grade 6 - A',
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
      studentName: 'Bilal Ahmed',
      className: 'Grade 8 - A',
      type: ScholarshipType.sportBased,
      scope: ScholarshipScope.admissionOnly,
      percentage: 50,
      status: ScholarshipStatus.approved,
      awardedDate: daysAgo(60),
    ),
  ];
}

// ── Transport ───────────────────────────────────────────────────────────────

List<TransportRoute> seedTransportRoutes() => const [
  TransportRoute(
    id: 'rt-01',
    schoolId: _schoolId,
    name: 'North Loop',
    vehicle: 'Van A (LEA-1234)',
    driverName: 'Kamran Iqbal',
    capacity: 20,
    monthlyFee: 2500,
  ),
  TransportRoute(
    id: 'rt-02',
    schoolId: _schoolId,
    name: 'City Center',
    vehicle: 'Bus B (LEB-5678)',
    driverName: 'Naveed Anjum',
    capacity: 40,
    monthlyFee: 2000,
  ),
];

List<TransportAssignment> seedTransportAssignments() => const [
  TransportAssignment(
    id: 'asg-01',
    routeId: 'rt-01',
    studentId: 'std-01',
    studentName: 'Ayaan Khan',
    className: 'Grade 6 - A',
  ),
  TransportAssignment(
    id: 'asg-02',
    routeId: 'rt-01',
    studentId: 'std-03',
    studentName: 'Hassan Raza',
    className: 'Grade 7 - B',
  ),
  TransportAssignment(
    id: 'asg-03',
    routeId: 'rt-02',
    studentId: 'std-05',
    studentName: 'Bilal Ahmed',
    className: 'Grade 8 - A',
  ),
];

// ── Yearly report rows ──────────────────────────────────────────────────────
// Phase-1 canned data. In Phase 2 this comes from grouping challans by the
// `academic_years` table (which doesn't exist yet), so it is mocked directly
// rather than derived from the single-term challan seed above.

List<YearlySummary> seedYearlySummaries() => const [
  YearlySummary(year: '2024–2025', expected: 4200000, collected: 3990000),
  YearlySummary(year: '2025–2026', expected: 4850000, collected: 3120000),
];