// Unit test for the admin dashboard aggregate — proves it derives consistent
// KPIs from the shared module seeds (attendance classes, staff, challans,
// notices) rather than inventing numbers.

import 'package:edumanage/features/attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import 'package:edumanage/features/dashboard/data/repositories/mock/in_memory_dashboard_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InMemoryDashboardRepository', () {
    final repo = InMemoryDashboardRepository();

    test('aggregates students, staff and notices from the seeds', () async {
      final result = await repo.adminDashboard();
      final s = result.getOrElse((f) => throw f);

      // Sum of studentCount across every seeded class (derived, so this stays
      // correct as the shared roster grows).
      final expectedStudents =
          roster.seedClasses.fold<int>(0, (sum, c) => sum + c.studentCount);
      expect(s.totalStudents, expectedStudents);
      // Four seeded staff, of which two have post "Teacher".
      expect(s.totalStaff, 4);
      expect(s.totalTeachers, 2);
      // Four seeded notices; the panel shows up to four.
      expect(s.activeNotices, 4);
      expect(s.recentNotices.length, 4);
      // Pending admissions is derived from the real admission pipeline (two
      // pending registrations seeded), not a hardcoded figure.
      expect(s.pendingAdmissions, 2);
    });

    test('splits fees into collected vs outstanding with an overdue count',
        () async {
      final s = (await repo.adminDashboard()).getOrElse((f) => throw f);

      // Paid challans: 8500 + 9200 + 2500.
      expect(s.feesCollected, 20200);
      // Two challans are explicitly overdue in the seed.
      expect(s.overdueChallans, 2);
      // Collection rate is a 0–1 fraction of billed fees.
      expect(s.collectionRate, greaterThan(0));
      expect(s.collectionRate, lessThan(1));
    });
  });
}
