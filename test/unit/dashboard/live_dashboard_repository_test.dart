// The admin dashboard aggregate must report what the repositories hold — the
// same roster, staff list, challan ledger and attendance register every other
// screen reads. It replaced an aggregate that read the seed files directly and
// filled the gaps with invented figures, so these tests pin both halves: the
// numbers are derived, and nothing is fabricated where there is no data.

import 'package:edumanage/features/dashboard/presentation/controllers/dashboard_providers.dart';
import 'package:edumanage/features/finance/presentation/controllers/finance_providers.dart';
import 'package:edumanage/features/students/data/repositories/mock/mock_student_data.dart'
    show StudentStatus;
import 'package:edumanage/features/students/presentation/controllers/student_providers.dart';
import 'package:edumanage/features/teachers/presentation/controllers/staff_providers.dart';
import 'package:edumanage/core/constants/app_constants.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

void main() {
  // The offline repositories behind the aggregate are Hive-backed.
  useHiveTestBoxes();

  ProviderContainer makeContainer() {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    return container;
  }

  group('LiveDashboardRepository', () {
    test('counts students and staff from the live repositories', () async {
      final container = makeContainer();
      final summary =
          (await container.read(dashboardRepositoryProvider).adminDashboard())
              .getOrElse((f) => throw StateError(f.message));

      final students = await container.read(studentsProvider.future);
      final staff = (await container.read(staffRepositoryProvider).fetchStaff())
          .getOrElse((_) => const []);

      // Derived, so growing the roster does not break this the way a hardcoded
      // total did — and only *active* students/staff count, matching what the
      // Students and Staff screens list.
      expect(
        summary.totalStudents,
        students.where((s) => s.status == StudentStatus.active).length,
      );
      expect(
        summary.totalStaff,
        staff.where((s) => s.status == StaffStatus.active).length,
      );
    });

    test('breaks fees down from the challan ledger', () async {
      final container = makeContainer();
      final summary =
          (await container.read(dashboardRepositoryProvider).adminDashboard())
              .getOrElse((f) => throw StateError(f.message));

      final challans =
          (await container.read(challanRepositoryProvider).fetchChallans())
              .getOrElse((_) => const []);

      expect(summary.feeStatusBreakdown.totalCount, challans.length);
      expect(
        summary.feeStatusBreakdown.paidCount,
        challans.where((c) => c.isSettled).length,
      );
      // Every challan lands in exactly one bucket.
      expect(
        summary.feeStatusBreakdown.paidCount +
            summary.feeStatusBreakdown.pendingCount +
            summary.feeStatusBreakdown.overdueCount,
        challans.length,
      );
    });

    test('reports six real months, the last of them the current one', () async {
      final container = makeContainer();
      final summary =
          (await container.read(dashboardRepositoryProvider).adminDashboard())
              .getOrElse((f) => throw StateError(f.message));

      const labels = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      expect(summary.feeCollectionSeries.length, 6);
      expect(
        summary.feeCollectionSeries.last.label,
        labels[DateTime.now().month - 1],
      );
      // The headline figure is this month's collections, not a running total.
      expect(
        summary.feesCollected,
        summary.feeCollectionSeries.last.collectedAmount,
      );
    });

    test('invents nothing it cannot measure', () async {
      final container = makeContainer();
      final summary =
          (await container.read(dashboardRepositoryProvider).adminDashboard())
              .getOrElse((f) => throw StateError(f.message));

      // No month-over-month history exists for the roster or the staff list, so
      // these must stay null rather than carry a decorative percentage.
      expect(summary.studentsDeltaPct, isNull);
      expect(summary.staffDelta, isNull);
      // The canned activity feed and schedule are gone; the page renders
      // neither, and serving fiction to a panel nobody shows is still fiction.
      expect(summary.recentActivity, isEmpty);
      expect(summary.todaysSchedule, isEmpty);
      // Attendance is a real ratio, never the old fixed 0.946.
      expect(summary.attendanceTodayPct, inInclusiveRange(0, 1));
    });
  });
}
