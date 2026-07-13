// Unit tests for the Challan lifecycle additions (audit §B.4): per-installment
// challan generation from a student fee plan, idempotent re-issue, and the
// per-row Edit action. Drives the in-memory repository directly.

import 'package:edumanage/features/finance/data/repositories/mock/in_memory_challan_repository.dart';
import 'package:edumanage/features/finance/domain/entities/fee_plan.dart';
import 'package:flutter_test/flutter_test.dart';

FeePlan _plan({int? installments, double tuition = 1200}) => FeePlan(
      id: 'fp-test',
      schoolId: 'demo-school',
      scope: PlanScope.studentPlan,
      className: 'Grade 6 - A',
      studentId: 'std-01',
      studentName: 'Ayaan Khan',
      tuition: tuition,
      installments: installments,
    );

void main() {
  group('generateInstallmentChallans', () {
    test('splits the plan total into N challans that sum to the total',
        () async {
      final repo = InMemoryChallanRepository();
      final result =
          await repo.generateInstallmentChallans(_plan(installments: 4, tuition: 1000));
      final created = result.getOrElse((f) => throw f);

      expect(created.length, 4);
      // Installment numbers are 1..N.
      expect(created.map((c) => c.installmentNumber), [1, 2, 3, 4]);
      // Amounts sum exactly to the base total (last absorbs rounding).
      final sum = created.fold<double>(0, (s, c) => s + c.amount);
      expect(sum, closeTo(1000, 1e-6));
      // Every generated challan starts unpaid.
      expect(created.every((c) => c.status == 'pending'), isTrue);
    });

    test('defaults to a single challan when installments is null', () async {
      final repo = InMemoryChallanRepository();
      final created =
          (await repo.generateInstallmentChallans(_plan())).getOrElse((f) => throw f);
      expect(created.length, 1);
      expect(created.single.installmentNumber, 1);
    });

    test('re-issuing replaces prior installment challans (idempotent)',
        () async {
      final repo = InMemoryChallanRepository();
      await repo.generateInstallmentChallans(_plan(installments: 3));
      await repo.generateInstallmentChallans(_plan(installments: 3));

      final all = (await repo.fetchChallans()).getOrElse((f) => throw f);
      // Scope to THIS plan's generated challans (by the title it stamps), so
      // pre-seeded std-01 challans don't confound the count.
      final mine = all.where(
        (c) => c.title == 'Fee Plan — Grade 6 - A' && c.installmentNumber != null,
      );
      // Exactly 3, not 6 — the second call replaced the first.
      expect(mine.length, 3);
    });

    test('rejects a plan with a zero total', () async {
      final repo = InMemoryChallanRepository();
      final result =
          await repo.generateInstallmentChallans(_plan(installments: 2, tuition: 0));
      expect(result.isLeft(), isTrue);
    });
  });

  group('editChallan', () {
    test('updates an existing challan in place', () async {
      final repo = InMemoryChallanRepository();
      final first =
          (await repo.fetchChallans()).getOrElse((f) => throw f).first;
      final edited = first.copyWith(title: 'Edited Title', amount: 9999);
      final result = await repo.editChallan(edited);
      expect(result.isRight(), isTrue);

      final reloaded = (await repo.fetchChallans())
          .getOrElse((f) => throw f)
          .firstWhere((c) => c.id == first.id);
      expect(reloaded.title, 'Edited Title');
      expect(reloaded.amount, 9999);
    });
  });
}
