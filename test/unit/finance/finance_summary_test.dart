import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/finance/domain/entities/fee_challan.dart';
import 'package:edumanage/features/finance/domain/entities/finance_summary.dart';
import 'package:flutter_test/flutter_test.dart';

FeeChallan _challan({
  required String id,
  required String studentId,
  required double amount,
  required String status,
  required int dueOffsetDays,
}) {
  final now = DateTime.now();
  return FeeChallan(
    id: id,
    schoolId: 's1',
    studentId: studentId,
    studentName: studentId,
    className: 'Grade 1',
    title: 'Fee',
    amount: amount,
    issueDate: now.subtract(const Duration(days: 30)),
    dueDate: now.add(Duration(days: dueOffsetDays)),
    status: status,
  );
}

void main() {
  group('FinanceSummary.fromChallans', () {
    test('empty list yields zeroes and 0 collection rate', () {
      final s = FinanceSummary.fromChallans([]);
      expect(s.expected, 0);
      expect(s.collected, 0);
      expect(s.pending, 0);
      expect(s.defaulters, 0);
      expect(s.collectionRate, 0);
    });

    test('aggregates expected/collected/pending and collection rate', () {
      final s = FinanceSummary.fromChallans([
        _challan(id: 'a', studentId: 's1', amount: 1000, status: FeeStatus.paid, dueOffsetDays: -5),
        _challan(id: 'b', studentId: 's2', amount: 500, status: FeeStatus.pending, dueOffsetDays: 5),
        _challan(id: 'c', studentId: 's3', amount: 1500, status: FeeStatus.overdue, dueOffsetDays: -2),
      ]);
      expect(s.expected, 3000);
      expect(s.collected, 1000);
      expect(s.pending, 2000);
      expect(s.collectionRate, closeTo(1000 / 3000, 1e-9));
    });

    test('defaulters counts distinct students with a past-due unpaid challan', () {
      final s = FinanceSummary.fromChallans([
        // s1 has two overdue challans -> counts once.
        _challan(id: 'a', studentId: 's1', amount: 100, status: FeeStatus.pending, dueOffsetDays: -1),
        _challan(id: 'b', studentId: 's1', amount: 100, status: FeeStatus.overdue, dueOffsetDays: -3),
        // s2 unpaid but not yet due -> not a defaulter.
        _challan(id: 'c', studentId: 's2', amount: 100, status: FeeStatus.pending, dueOffsetDays: 4),
        // s3 paid -> never a defaulter even if past due.
        _challan(id: 'd', studentId: 's3', amount: 100, status: FeeStatus.paid, dueOffsetDays: -10),
      ]);
      expect(s.defaulters, 1);
    });
  });
}
