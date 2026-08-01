// End-to-end workflow tests for the Finance module, driven through the same
// controllers the screens use — so they prove the *behaviour* a user gets, not
// just that a repository method exists.
//
// Why here and not in a widget test: these flows persist through Hive, and a
// `testWidgets` body runs on a fake clock where real file I/O never completes.
// A widget test can prove the button opens the right dialog; only a real-async
// test can prove the record actually changed. The widget suite covers the
// former, this file covers the latter.

import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/finance/domain/entities/fee_plan.dart';
import 'package:edumanage/features/finance/presentation/controllers/challan_controller.dart';
import 'package:edumanage/features/finance/presentation/controllers/fee_plan_controllers.dart';
import 'package:edumanage/features/finance/presentation/controllers/scholarship_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

void main() {
  useHiveTestBoxes();

  ProviderContainer makeContainer() {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    return container;
  }

  group('class fee plans', () {
    test('deleting a plan removes it and returns its class to the queue',
        () async {
      final container = makeContainer();

      final before = await container.read(classFeePlanControllerProvider.future);
      final queueBefore =
          (await container.read(classesWithoutPlanProvider.future)).length;
      final target = before.first;

      await container
          .read(classFeePlanControllerProvider.notifier)
          .delete(target.id);

      final after = await container.read(classFeePlanControllerProvider.future);
      expect(after.length, before.length - 1);
      expect(after.any((p) => p.id == target.id), isFalse);

      // The New Classes work queue is derived, so it must grow by exactly one.
      final queueAfter =
          (await container.read(classesWithoutPlanProvider.future)).length;
      expect(queueAfter, queueBefore + 1);
      expect(
        (await container.read(classesWithoutPlanProvider.future))
            .any((c) => c.id == target.classId),
        isTrue,
      );
    });

    test('creating a plan for a queued class removes it from the queue',
        () async {
      final container = makeContainer();

      final queue = await container.read(classesWithoutPlanProvider.future);
      expect(queue, isNotEmpty, reason: 'demo data must have an unplanned class');
      final target = queue.first;

      await container.read(classFeePlanControllerProvider.notifier).save(
            FeePlan(
              id: '',
              schoolId: 'demo-school',
              scope: PlanScope.classPlan,
              classId: target.id,
              className: target.name,
              tuition: 7000,
            ),
          );

      final queueAfter =
          await container.read(classesWithoutPlanProvider.future);
      expect(queueAfter.any((c) => c.id == target.id), isFalse);
      expect(queueAfter.length, queue.length - 1);
    });
  });

  group('scholarships', () {
    test('approving a pending award flips its status', () async {
      final container = makeContainer();

      final before = await container.read(scholarshipControllerProvider.future);
      final pending = before.firstWhere(
        (s) => s.status == ScholarshipStatus.pending,
      );

      await container
          .read(scholarshipControllerProvider.notifier)
          .updateStatus(pending.id, ScholarshipStatus.approved);

      final after = await container.read(scholarshipControllerProvider.future);
      final updated = after.firstWhere((s) => s.id == pending.id);
      expect(updated.status, ScholarshipStatus.approved);
      // Nothing else moved.
      expect(after.length, before.length);
    });
  });

  group('challans', () {
    test('editing a challan persists the new title', () async {
      final container = makeContainer();

      final before = await container.read(challanControllerProvider.future);
      final target = before.first;

      await container
          .read(challanControllerProvider.notifier)
          .editChallan(target.copyWith(title: 'Reissued Tuition'));

      final after = await container.read(challanControllerProvider.future);
      final updated = after.firstWhere((c) => c.id == target.id);
      expect(updated.title, 'Reissued Tuition');
      expect(after.length, before.length);
    });

    test('marking a challan paid stamps it paid', () async {
      final container = makeContainer();

      final before = await container.read(challanControllerProvider.future);
      final unpaid = before.firstWhere((c) => c.status != FeeStatus.paid);

      await container.read(challanControllerProvider.notifier).markPaid(
            unpaid.id,
          );

      final after = await container.read(challanControllerProvider.future);
      final updated = after.firstWhere((c) => c.id == unpaid.id);
      expect(updated.status, FeeStatus.paid);
      expect(updated.paidDate, isNotNull);
    });
  });
}
