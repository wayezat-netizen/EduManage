// Unit test for the admin dashboard aggregate — proves it derives consistent
// KPIs from the shared module seeds (attendance classes, staff, challans)
// rather than inventing numbers.

import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import 'package:edumanage/features/dashboard/data/repositories/mock/in_memory_dashboard_repository.dart';
import 'package:edumanage/features/finance/data/repositories/mock/mock_finance_data.dart';
import 'package:edumanage/features/teachers/data/repositories/mock/mock_staff_data.dart';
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
      // Derived from the staff seed, so adding a staff member does not break
      // this the way the old hardcoded "4" did.
      expect(s.totalStaff, seedStaff().length);
    });

    test('splits fees into collected vs billed with a status breakdown',
        () async {
      final s = (await repo.adminDashboard()).getOrElse((f) => throw f);

      // Every expectation is derived from the challan seed: the dashboard's job
      // is to aggregate that seed faithfully, and hardcoded totals here went
      // stale the moment the demo-login challans were added.
      final challans = seedChallans();
      final paid = challans.where((c) => c.status == FeeStatus.paid);
      final pending = challans.where((c) => c.status == FeeStatus.pending);
      final overdue = challans.where((c) => c.status == FeeStatus.overdue);

      expect(s.feesCollected, paid.fold<double>(0, (sum, c) => sum + c.amount));
      expect(s.feeStatusBreakdown.paidCount, paid.length);
      expect(s.feeStatusBreakdown.pendingCount, pending.length);
      expect(s.feeStatusBreakdown.overdueCount, overdue.length);
      expect(s.feeStatusBreakdown.totalCount, challans.length);
      expect(
        s.feeStatusBreakdown.paidPct,
        closeTo(paid.length / challans.length, 0.0001),
      );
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
