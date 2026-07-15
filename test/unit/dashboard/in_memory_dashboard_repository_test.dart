// Unit test for the admin dashboard aggregate — proves it derives consistent
// KPIs from the shared module seeds (attendance classes, staff, challans)
// rather than inventing numbers.

import 'package:edumanage/features/attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import 'package:edumanage/features/dashboard/data/repositories/mock/in_memory_dashboard_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InMemoryDashboardRepository', () {
    final repo = InMemoryDashboardRepository();

    test('aggregates students and staff from the shared seeds', () async {
      final result = await repo.adminDashboard();
      final s = result.getOrElse((f) => throw f);

      // Sum of studentCount across every seeded class (derived, so this stays
      // correct as the shared roster grows).
      final expectedStudents =
          roster.seedClasses.fold<int>(0, (sum, c) => sum + c.studentCount);
      expect(s.totalStudents, expectedStudents);
      // Four seeded staff.
      expect(s.totalStaff, 4);
    });

    test('splits fees into collected vs billed with a status breakdown',
        () async {
      final s = (await repo.adminDashboard()).getOrElse((f) => throw f);

      // Paid challans: 8500 + 9200 + 2500.
      expect(s.feesCollected, 20200);
      // 3 paid, 3 pending (none past due), 2 explicitly overdue — 8 total.
      expect(s.feeStatusBreakdown.paidCount, 3);
      expect(s.feeStatusBreakdown.pendingCount, 3);
      expect(s.feeStatusBreakdown.overdueCount, 2);
      expect(s.feeStatusBreakdown.totalCount, 8);
      expect(s.feeStatusBreakdown.paidPct, closeTo(3 / 8, 0.0001));
    });

    test('produces a 6-point fee collection series ending at the actual totals',
        () async {
      final s = (await repo.adminDashboard()).getOrElse((f) => throw f);

      expect(s.feeCollectionSeries.length, 6);
      expect(s.feeCollectionSeries.last.collectedAmount, s.feesCollected);
      expect(s.feeCollectionSeries.first.collectedAmount, lessThan(s.feesCollected));
    });

    test('seeds a non-empty recent-activity feed', () async {
      final s = (await repo.adminDashboard()).getOrElse((f) => throw f);
      expect(s.recentActivity, isNotEmpty);
    });
  });
}
