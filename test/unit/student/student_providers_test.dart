import 'package:edumanage/features/student/presentation/controllers/student_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

void main() {
  // The repositories under test are Hive-backed, so the boxes must be open.
  useHiveTestBoxes();

  group('Student module', () {
    test('dashboard summary is measured, never canned', () async {
      // The aggregate used to return four constants (94% attendance, 4 unread
      // notices, 5 classes today). Now every figure is read from a repository,
      // so a signed-out reader — who has no roster row — gets zeros, not
      // another student's numbers.
      final container = ProviderContainer(
        overrides: [currentStudentIdProvider.overrideWithValue('')],
      );
      addTearDown(container.dispose);

      final s = (await container.read(studentRepositoryProvider).dashboard())
          .getOrElse((f) => throw StateError(f.message));
      expect(s.attendancePct, inInclusiveRange(0, 1));
      expect(s.attendancePct, 0);
      expect(s.classesToday, 0);
      expect(s.nextClass, isNull);
      expect(s.hasDues, s.feesDue > 0);
    });

    test('studentFeeChallans returns only this student\'s challans', () async {
      // Identity comes from the authenticated user via currentStudentIdProvider
      // — never a hardcoded fallback. Override it to a known student with dues
      // and assert every challan returned belongs to exactly that student
      // (data-isolation guarantee).
      final container = ProviderContainer(
        overrides: [currentStudentIdProvider.overrideWithValue(demoStudentId)],
      );
      addTearDown(container.dispose);

      final challans = await container.read(studentFeeChallansProvider.future);
      expect(challans, isNotEmpty);
      expect(
        challans.every((c) => c.studentId == demoStudentId),
        isTrue,
      );
    });

    test('dashboard feesDue is derived from this student\'s unpaid challans',
        () async {
      // Cross-module sync: the Student dashboard KPI must equal the sum of the
      // student's own unpaid challans from the shared finance repo — never a
      // static number that could drift from their Fee Status page.
      final container = ProviderContainer(
        overrides: [currentStudentIdProvider.overrideWithValue(demoStudentId)],
      );
      addTearDown(container.dispose);

      final challans = await container.read(studentFeeChallansProvider.future);
      final expectedDue = challans
          .where((c) => c.status != 'paid')
          .fold<double>(0, (sum, c) => sum + c.amount);

      final summary =
          await container.read(studentDashboardControllerProvider.future);
      expect(summary.feesDue, expectedDue);
      expect(summary.feesDue, greaterThan(0)); // std-02 has real dues
    });
  });
}
