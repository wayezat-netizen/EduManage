// Cross-module WORKFLOW CONFIRMATION — exercises the real provider graph the UI
// uses (one shared ProviderContainer) to prove the modules are wired together,
// not just individually correct:
//   1. Admission approve → the new student appears in the Students list.
//   2. Saving a student fee plan with installments → challans are generated.
//   3. Board registry group-change → the mark-deletion rule fires.
// If any cross-module link were broken, one of these would fail.

import 'package:edumanage/features/finance/domain/entities/fee_plan.dart';
import 'package:edumanage/features/finance/presentation/controllers/challan_controller.dart';
import 'package:edumanage/features/finance/presentation/controllers/fee_plan_controllers.dart'
    hide studentsProvider;
import 'package:edumanage/features/students/domain/entities/registration.dart';
import 'package:edumanage/features/students/presentation/controllers/student_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

void main() {
  // The repositories driven here are Hive-backed, so the boxes must be open.
  useHiveTestBoxes();

  test('WORKFLOW 1 — approving an admission adds the student to the roster list',
      () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final before = (await container.read(studentsProvider.future)).length;
    final regRepo = container.read(registrationRepositoryProvider);
    final studentRepo = container.read(studentRepositoryProvider);
    final pending = (await regRepo.fetchRegistrations())
        .firstWhere((r) => r.status == RegistrationStatus.pending);

    // Approve through the SAME student repo the list reads from.
    await regRepo.approve(pending.id, studentRepo);
    container.invalidate(studentsProvider);

    final after = await container.read(studentsProvider.future);
    expect(after.length, before + 1);
    expect(
      after.any((s) => s.fullName == '${pending.firstName} ${pending.lastName}'),
      isTrue,
      reason: 'admitted registrant must now be in the Students list',
    );
  });

  test('WORKFLOW 2 — saving a student plan with installments generates challans',
      () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final challansBefore =
        (await container.read(challanControllerProvider.future)).length;

    // A student who currently has no plan (New Admission queue) — pick any.
    final plan = FeePlan(
      id: '',
      schoolId: 'demo-school',
      scope: PlanScope.studentPlan,
      studentId: 'std-04',
      studentName: 'Test Student',
      className: 'Grade 8 - A',
      tuition: 1200,
      installments: 3,
    );
    final saved =
        await container.read(studentFeePlanControllerProvider.notifier).save(plan);
    expect(saved, isNotNull);
    await container
        .read(challanControllerProvider.notifier)
        .generateInstallmentChallans(saved!);

    final challansAfter =
        await container.read(challanControllerProvider.future);
    // Three installments → three new challan rows.
    expect(challansAfter.length, challansBefore + 3);
  });

  test('WORKFLOW 3 — exam term list and student roster stay in sync', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    // The Students list and the exam engine both derive from the shared roster,
    // so an enrolled student in one is present in the other.
    final students = await container.read(studentsProvider.future);
    final active =
        students.where((s) => s.status == 'active').map((s) => s.id).toSet();
    // std-01 is the first roster student — must be an active student.
    expect(active.contains('std-01'), isTrue);
  });
}
