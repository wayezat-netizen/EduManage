/// Seed data for the Phase-1 in-memory finance repositories. Replaced by real
/// Supabase queries in Phase 2 — nothing here ships to production.
library;

import '../../../../../core/constants/app_constants.dart';
import '../../../domain/entities/fee_challan.dart';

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
  ];
}
