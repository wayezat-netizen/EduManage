import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/finance/data/repositories/fee_report_repository_impl.dart';
import 'package:edumanage/features/finance/data/repositories/mock/in_memory_challan_repository.dart';
import 'package:edumanage/features/finance/data/repositories/mock/in_memory_fee_plan_repository.dart';
import 'package:edumanage/features/finance/data/repositories/mock/in_memory_scholarship_repository.dart';
import 'package:edumanage/features/finance/data/repositories/mock/in_memory_transport_repository.dart';
import 'package:edumanage/features/finance/domain/entities/fee_plan.dart';
import 'package:edumanage/features/finance/domain/entities/scholarship.dart';
import 'package:edumanage/features/finance/domain/entities/transport_route.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

void main() {
  useHiveTestBoxes();

  group('InMemoryFeePlanRepository', () {
    test('savePlan with a blank id adds a new class plan with an assigned id',
        () async {
      final repo = InMemoryFeePlanRepository();
      final before = (await repo.fetchClassPlans()).getOrElse((_) => []);

      final saved = (await repo.savePlan(
        const FeePlan(
          id: '',
          schoolId: 's1',
          scope: PlanScope.classPlan,
          classId: 'cls-99',
          className: 'Grade 10 - A',
          tuition: 11000,
        ),
      ))
          .getOrElse((f) => throw StateError(f.message));

      expect(saved.id, isNotEmpty);
      final after = (await repo.fetchClassPlans()).getOrElse((_) => []);
      expect(after.length, before.length + 1);
    });

    test('savePlan updates an existing plan in place', () async {
      final repo = InMemoryFeePlanRepository();
      final existing =
          (await repo.fetchClassPlans()).getOrElse((_) => []).first;

      await repo.savePlan(existing.copyWith(tuition: 99999));

      final reloaded = (await repo.fetchClassPlans())
          .getOrElse((_) => [])
          .firstWhere((p) => p.id == existing.id);
      expect(reloaded.tuition, 99999);
    });

    test('deletePlan removes a student plan', () async {
      final repo = InMemoryFeePlanRepository();
      final target =
          (await repo.fetchStudentPlans()).getOrElse((_) => []).first;

      await repo.deletePlan(target.id);

      final after = (await repo.fetchStudentPlans()).getOrElse((_) => []);
      expect(after.any((p) => p.id == target.id), isFalse);
    });
  });

  group('InMemoryScholarshipRepository', () {
    test('award assigns an id and appends the record', () async {
      final repo = InMemoryScholarshipRepository();
      final before = (await repo.fetchScholarships()).getOrElse((_) => []);

      final saved = (await repo.award(
        Scholarship(
          id: '',
          schoolId: 's1',
          studentId: 'std-09',
          studentName: 'New Student',
          className: 'Grade 6 - A',
          type: ScholarshipType.meritBased,
          scope: ScholarshipScope.tuitionOnly,
          percentage: 20,
          status: ScholarshipStatus.pending,
          awardedDate: DateTime.now(),
        ),
      ))
          .getOrElse((f) => throw StateError(f.message));

      expect(saved.id, isNotEmpty);
      final after = (await repo.fetchScholarships()).getOrElse((_) => []);
      expect(after.length, before.length + 1);
    });

    test('updateStatus flips a pending award to approved', () async {
      final repo = InMemoryScholarshipRepository();
      final pending = (await repo.fetchScholarships())
          .getOrElse((_) => [])
          .firstWhere((s) => s.status == ScholarshipStatus.pending);

      final updated = (await repo.updateStatus(
        pending.id,
        ScholarshipStatus.approved,
      ))
          .getOrElse((f) => throw StateError(f.message));

      expect(updated.status, ScholarshipStatus.approved);
    });

    test('updateStatus on a missing id returns a Failure', () async {
      final repo = InMemoryScholarshipRepository();
      final result =
          await repo.updateStatus('nope', ScholarshipStatus.approved);
      expect(result.isLeft(), isTrue);
    });
  });

  group('InMemoryTransportRepository', () {
    test('assign then unassign round-trips', () async {
      final repo = InMemoryTransportRepository();
      const routeId = 'rt-01';
      final before =
          (await repo.fetchAssignments(routeId)).getOrElse((_) => []);

      final created = (await repo.assign(
        const TransportAssignment(
          id: '',
          routeId: routeId,
          studentId: 'std-08',
          studentName: 'Usman Tariq',
          className: 'Grade 9 - A',
        ),
      ))
          .getOrElse((f) => throw StateError(f.message));

      var current = (await repo.fetchAssignments(routeId)).getOrElse((_) => []);
      expect(current.length, before.length + 1);

      await repo.unassign(created.id);
      current = (await repo.fetchAssignments(routeId)).getOrElse((_) => []);
      expect(current.length, before.length);
    });

    test('assigning the same student to a route twice fails', () async {
      final repo = InMemoryTransportRepository();
      final existing =
          (await repo.fetchAssignments('rt-01')).getOrElse((_) => []).first;

      final result = await repo.assign(
        TransportAssignment(
          id: '',
          routeId: 'rt-01',
          studentId: existing.studentId,
          studentName: existing.studentName,
          className: existing.className,
        ),
      );
      expect(result.isLeft(), isTrue);
    });

    test('deleteRoute also drops that route\'s assignments', () async {
      final repo = InMemoryTransportRepository();
      await repo.deleteRoute('rt-01');

      final routes = (await repo.fetchRoutes()).getOrElse((_) => []);
      expect(routes.any((r) => r.id == 'rt-01'), isFalse);
      final assignments =
          (await repo.fetchAssignments('rt-01')).getOrElse((_) => []);
      expect(assignments, isEmpty);
    });
  });

  group('FeeReportRepositoryImpl breakdowns', () {
    test('byClass summaries sum back to the overall expected', () async {
      final repo = FeeReportRepositoryImpl(InMemoryChallanRepository());
      final overall =
          (await repo.summary()).getOrElse((f) => throw StateError(f.message));
      final byClass =
          (await repo.byClass()).getOrElse((f) => throw StateError(f.message));

      final summed = byClass.fold<double>(
        0,
        (acc, row) => acc + row.summary.expected,
      );
      expect(summed, overall.expected);
      expect(byClass, isNotEmpty);
    });

    test('yearly rolls the live challans up by academic session', () async {
      final challans = InMemoryChallanRepository();
      final repo = FeeReportRepositoryImpl(challans);
      final yearly =
          (await repo.yearly()).getOrElse((f) => throw StateError(f.message));

      expect(yearly, isNotEmpty);
      // Sessions run July–June, so every label is `YYYY-YYYY+1`.
      for (final y in yearly) {
        final parts = y.year.split('-').map(int.parse).toList();
        expect(parts[1], parts[0] + 1, reason: 'bad session label ${y.year}');
        expect(y.remaining, closeTo(y.expected - y.collected, 0.01));
      }
      // Rows are ordered oldest session first.
      final labels = yearly.map((y) => y.year).toList();
      expect(labels, orderedEquals([...labels]..sort()));

      // The rollup accounts for every challan: the sessions' expected figures
      // sum to the school-wide expected.
      final overall = (await repo.summary())
          .getOrElse((f) => throw StateError(f.message));
      final summed = yearly.fold<double>(0, (s, y) => s + y.expected);
      expect(summed, closeTo(overall.expected, 0.01));
    });

    test('yearly reflects a payment being taken', () async {
      final challans = InMemoryChallanRepository();
      final repo = FeeReportRepositoryImpl(challans);
      final before = (await repo.yearly())
          .getOrElse((f) => throw StateError(f.message))
          .fold<double>(0, (s, y) => s + y.collected);

      // Settle an unpaid challan; the yearly rollup must move with it. The
      // old canned-seed implementation never changed.
      final unpaid = (await challans.fetchChallans())
          .getOrElse((f) => throw StateError(f.message))
          .firstWhere((c) => !c.isSettled);
      await challans.markPaid(unpaid.id);

      final after = (await repo.yearly())
          .getOrElse((f) => throw StateError(f.message))
          .fold<double>(0, (s, y) => s + y.collected);
      expect(after, closeTo(before + unpaid.balance, 0.01));
    });
  });
}
