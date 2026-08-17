// Unit tests for the Challan lifecycle (audit §B.4): per-installment challan
// generation from a student fee plan, idempotent re-issue, the per-row Edit
// action, and settlement — part payments and receipts, month-end carry-forward
// of unpaid balances, and the monthly challan run. Drives the in-memory
// repository directly.

import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/finance/data/repositories/mock/in_memory_challan_repository.dart';
import 'package:edumanage/features/finance/domain/entities/fee_challan.dart';
import 'package:edumanage/features/finance/domain/entities/fee_plan.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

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

/// A full joining plan: 28,000 of one-off fees + 12,000 tuition over 3.
FeePlan _joiningPlan({int installments = 3, double tuition = 12000}) => FeePlan(
      id: 'fp-join',
      schoolId: 'demo-school',
      scope: PlanScope.studentPlan,
      className: 'Class 1',
      studentId: 'std-join',
      studentName: 'Ayesha Khan',
      admission: 15000,
      annual: 8000,
      security: 5000,
      tuition: tuition,
      installments: installments,
    );

void main() {
  useHiveTestBoxes();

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

    test('due dates land in consecutive months, never skipping one', () async {
      final repo = InMemoryChallanRepository();
      final created = (await repo.generateInstallmentChallans(
        _plan(installments: 6, tuition: 1200),
      )).getOrElse((f) => throw f);

      // Regression: `DateTime(y, m + n, day)` rolls overflow forward, so a plan
      // created on the 31st produced Feb 31 → 3 March — instalments 1 and 2
      // both landed in March and February was never billed.
      final months = created
          .map((c) => c.dueDate.year * 12 + c.dueDate.month)
          .toList();
      for (var i = 1; i < months.length; i++) {
        expect(
          months[i] - months[i - 1],
          1,
          reason: 'instalment ${i + 1} must be exactly one month after $i',
        );
      }
      expect(months.toSet().length, months.length, reason: 'no shared months');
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
      // Scope to THIS plan's generated challans (by the title prefix it
      // stamps — each installment adds its own suffix), so pre-seeded std-01
      // challans don't confound the count.
      final mine = all.where(
        (c) =>
            c.title.startsWith('Fee Plan — Grade 6 - A') &&
            c.installmentNumber != null,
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

  // ── Settlement ─────────────────────────────────────────────────────────────

  Future<List<FeeChallan>> challansFor(
    InMemoryChallanRepository repo,
    String studentId,
  ) async {
    final all = (await repo.fetchChallans()).getOrElse((f) => throw f);
    return all.where((c) => c.studentId == studentId).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  }

  group('recordPayment', () {
    test('a part payment leaves a balance and writes a receipt', () async {
      final repo = InMemoryChallanRepository();
      await repo.generateInstallmentChallans(_joiningPlan());
      final first = (await challansFor(repo, 'std-join')).first;
      expect(first.payable, 32000); // 28,000 joining + 4,000 tuition

      final payment = (await repo.recordPayment(
        challanId: first.id,
        amount: 20000,
        method: PaymentMethod.cash,
      )).getOrElse((f) => throw f);

      expect(payment.amount, 20000);
      expect(payment.balanceAfter, 12000);
      expect(payment.receiptNo, startsWith('RCPT-'));

      final after = (await challansFor(repo, 'std-join')).first;
      expect(after.amountPaid, 20000);
      expect(after.balance, 12000);
      expect(after.status, FeeStatus.partial);
      expect(after.isSettled, isFalse);
    });

    test('payments accumulate until the challan settles', () async {
      final repo = InMemoryChallanRepository();
      await repo.generateInstallmentChallans(_joiningPlan());
      final first = (await challansFor(repo, 'std-join')).first;

      await repo.recordPayment(
        challanId: first.id,
        amount: 20000,
        method: PaymentMethod.cash,
      );
      await repo.recordPayment(
        challanId: first.id,
        amount: 12000,
        method: PaymentMethod.bank,
      );

      final after = (await challansFor(repo, 'std-join')).first;
      expect(after.amountPaid, 32000);
      expect(after.balance, 0);
      expect(after.status, FeeStatus.paid);
      expect(after.paidDate, isNotNull);

      final receipts = (await repo.fetchPayments()).getOrElse((f) => throw f);
      expect(receipts.where((p) => p.challanId == first.id).length, 2);
    });

    test('refuses more than the outstanding balance', () async {
      final repo = InMemoryChallanRepository();
      await repo.generateInstallmentChallans(_joiningPlan());
      final first = (await challansFor(repo, 'std-join')).first;

      final res = await repo.recordPayment(
        challanId: first.id,
        amount: 40000,
        method: PaymentMethod.cash,
      );

      expect(res.isLeft(), isTrue);
      expect((await challansFor(repo, 'std-join')).first.amountPaid, 0);
    });

    test('refuses zero and negative amounts', () async {
      final repo = InMemoryChallanRepository();
      await repo.generateInstallmentChallans(_joiningPlan());
      final first = (await challansFor(repo, 'std-join')).first;

      for (final bad in [0.0, -500.0]) {
        expect(
          (await repo.recordPayment(
            challanId: first.id,
            amount: bad,
            method: PaymentMethod.cash,
          )).isLeft(),
          isTrue,
          reason: '$bad should be rejected',
        );
      }
    });

    test('markPaid settles the balance and still leaves a receipt', () async {
      final repo = InMemoryChallanRepository();
      await repo.generateInstallmentChallans(_joiningPlan());
      final first = (await challansFor(repo, 'std-join')).first;

      await repo.markPaid(first.id);

      final after = (await challansFor(repo, 'std-join')).first;
      expect(after.status, FeeStatus.paid);
      expect(after.balance, 0);
      final receipts = (await repo.fetchPayments())
          .getOrElse((f) => throw f)
          .where((p) => p.challanId == first.id);
      expect(receipts.single.amount, 32000);
    });
  });

  group('carryForwardOverdue', () {
    test('moves an unpaid balance onto the next challan', () async {
      final repo = InMemoryChallanRepository();
      await repo.generateInstallmentChallans(_joiningPlan());
      final first = (await challansFor(repo, 'std-join')).first;

      await repo.recordPayment(
        challanId: first.id,
        amount: 20000,
        method: PaymentMethod.cash,
      );
      await repo.carryForwardOverdue(
        asOf: first.dueDate.add(const Duration(days: 1)),
      );

      final list = await challansFor(repo, 'std-join');
      // The source is closed — the debt moved, it was not paid.
      expect(list[0].status, FeeStatus.carriedOver);
      expect(list[0].isOverdue, isFalse);
      expect(list[0].carriedToChallanId, list[1].id);

      // The target demands its own tuition plus the shortfall.
      expect(list[1].arrears, 12000);
      expect(list[1].amount, 4000);
      expect(list[1].payable, 16000);
    });

    test('the total still owed is unchanged by the roll-forward', () async {
      final repo = InMemoryChallanRepository();
      await repo.generateInstallmentChallans(_joiningPlan());
      final before = await challansFor(repo, 'std-join');
      final owedBefore = before.fold<double>(0, (s, c) => s + c.balance);

      await repo.carryForwardOverdue(
        asOf: before.first.dueDate.add(const Duration(days: 1)),
      );

      final owedAfter = (await challansFor(repo, 'std-join'))
          .where((c) => c.status != FeeStatus.carriedOver)
          .fold<double>(0, (s, c) => s + c.balance);
      expect(owedAfter, owedBefore);
    });

    test('is idempotent — a second run moves nothing extra', () async {
      final repo = InMemoryChallanRepository();
      await repo.generateInstallmentChallans(_joiningPlan());
      final first = (await challansFor(repo, 'std-join')).first;
      final asOf = first.dueDate.add(const Duration(days: 1));

      await repo.carryForwardOverdue(asOf: asOf);
      final afterFirst = await challansFor(repo, 'std-join');
      await repo.carryForwardOverdue(asOf: asOf);
      final afterSecond = await challansFor(repo, 'std-join');

      expect(
        afterSecond.map((c) => c.arrears).toList(),
        afterFirst.map((c) => c.arrears).toList(),
        reason: 'a closed challan must not be rolled twice',
      );
    });

    test('leaves the debt visible when there is nothing to roll into',
        () async {
      final repo = InMemoryChallanRepository();
      await repo.generateInstallmentChallans(_joiningPlan(installments: 1));
      final only = (await challansFor(repo, 'std-join')).single;

      await repo.carryForwardOverdue(
        asOf: only.dueDate.add(const Duration(days: 1)),
      );

      final after = (await challansFor(repo, 'std-join')).single;
      // Not closed, nothing pointed at, and the full debt still on it — the
      // student simply keeps an outstanding challan. (isOverdue is deliberately
      // not asserted: it reads the wall clock, not the injected asOf.)
      expect(after.status, isNot(FeeStatus.carriedOver));
      expect(after.carriedToChallanId, isNull);
      expect(after.balance, 40000);
    });

    test('a settled challan is never rolled', () async {
      final repo = InMemoryChallanRepository();
      await repo.generateInstallmentChallans(_joiningPlan());
      final first = (await challansFor(repo, 'std-join')).first;
      await repo.markPaid(first.id);

      await repo.carryForwardOverdue(
        asOf: first.dueDate.add(const Duration(days: 1)),
      );

      final list = await challansFor(repo, 'std-join');
      expect(list[0].status, FeeStatus.paid);
      expect(list[1].arrears, 0);
    });
  });

  group('issueMonthlyChallans', () {
    test('issues one tuition-only challan for the month', () async {
      final repo = InMemoryChallanRepository();
      final created = (await repo.issueMonthlyChallans(
        studentPlans: [_joiningPlan()],
        asOf: DateTime(2026, 9, 1),
      )).getOrElse((f) => throw f);

      expect(created, hasLength(1));
      // Tuition share only — joining fees are not re-charged every month.
      expect(created.single.amount, 4000);
      expect(created.single.billingPeriod, '2026-09');
      expect(created.single.title, contains('2026-09'));
    });

    test('does not re-issue a month that already has a challan', () async {
      final repo = InMemoryChallanRepository();
      final asOf = DateTime(2026, 9, 1);
      await repo.issueMonthlyChallans(
        studentPlans: [_joiningPlan()],
        asOf: asOf,
      );
      final second = (await repo.issueMonthlyChallans(
        studentPlans: [_joiningPlan()],
        asOf: asOf,
      )).getOrElse((f) => throw f);

      expect(second, isEmpty);
      expect((await challansFor(repo, 'std-join')).length, 1);
    });

    test('a new month produces a new challan', () async {
      final repo = InMemoryChallanRepository();
      await repo.issueMonthlyChallans(
        studentPlans: [_joiningPlan()],
        asOf: DateTime(2026, 9, 1),
      );
      final october = (await repo.issueMonthlyChallans(
        studentPlans: [_joiningPlan()],
        asOf: DateTime(2026, 10, 1),
      )).getOrElse((f) => throw f);

      expect(october, hasLength(1));
      expect(october.single.billingPeriod, '2026-10');
      expect((await challansFor(repo, 'std-join')).length, 2);
    });

    test('skips a plan with no tuition', () async {
      final repo = InMemoryChallanRepository();
      final created = (await repo.issueMonthlyChallans(
        studentPlans: [_joiningPlan().copyWith(tuition: 0)],
        asOf: DateTime(2026, 9, 1),
      )).getOrElse((f) => throw f);

      expect(created, isEmpty);
    });
  });

  test('end to end: part pay, roll forward, next month, settle', () async {
    final repo = InMemoryChallanRepository();
    await repo.generateInstallmentChallans(_joiningPlan());
    final first = (await challansFor(repo, 'std-join')).first;

    // The family pays what they can at the counter.
    await repo.recordPayment(
      challanId: first.id,
      amount: 25000,
      method: PaymentMethod.cash,
      note: 'part payment at counter',
    );
    // The month rolls over with 7,000 still owing.
    await repo.carryForwardOverdue(
      asOf: first.dueDate.add(const Duration(days: 1)),
    );

    final next = (await challansFor(repo, 'std-join'))[1];
    expect(next.arrears, 7000);
    expect(next.payable, 11000); // 4,000 tuition + 7,000 arrears

    // They clear it the following month.
    await repo.markPaid(next.id);
    final settled = (await challansFor(repo, 'std-join'))[1];
    expect(settled.balance, 0);
    expect(settled.status, FeeStatus.paid);

    // The ledger holds both receipts and they sum to what was taken.
    final receipts = (await repo.fetchPayments())
        .getOrElse((f) => throw f)
        .where((p) => p.studentId == 'std-join')
        .toList();
    expect(receipts, hasLength(2));
    expect(receipts.fold<double>(0, (s, p) => s + p.amount), 36000);
  });

  group('verifyPayment', () {
    // The principal's decision has to survive a re-read — it used to be
    // returned to the caller and never written down.
    Future<(InMemoryChallanRepository, String)> takeAPayment() async {
      final repo = InMemoryChallanRepository();
      await repo.generateInstallmentChallans(_joiningPlan());
      final challan = (await challansFor(repo, 'std-join')).first;
      final payment = (await repo.recordPayment(
        challanId: challan.id,
        amount: 5000,
        method: PaymentMethod.cash,
        proofImageUrl: 'https://example.test/receipt.png',
      )).getOrElse((f) => throw f);
      expect(payment.verificationStatus, 'pending');
      return (repo, payment.id);
    }

    test('an approval is persisted against the receipt', () async {
      final (repo, paymentId) = await takeAPayment();
      await repo.verifyPayment(
        paymentId: paymentId,
        verifiedBy: 'user-1',
        approve: true,
      );

      final stored = (await repo.fetchPayments())
          .getOrElse((f) => throw f)
          .firstWhere((p) => p.id == paymentId);
      expect(stored.verificationStatus, 'verified');
      expect(stored.verifiedBy, 'user-1');
      expect(stored.verifiedAt, isNotNull);
      expect(stored.rejectionReason, isNull);
    });

    test('a rejection keeps its reason', () async {
      final (repo, paymentId) = await takeAPayment();
      await repo.verifyPayment(
        paymentId: paymentId,
        verifiedBy: 'user-1',
        approve: false,
        rejectionReason: 'Screenshot unreadable',
      );

      final stored = (await repo.fetchPayments())
          .getOrElse((f) => throw f)
          .firstWhere((p) => p.id == paymentId);
      expect(stored.verificationStatus, 'rejected');
      expect(stored.rejectionReason, 'Screenshot unreadable');
    });

    test('an unknown receipt fails rather than inventing one', () async {
      final repo = InMemoryChallanRepository();
      final result = await repo.verifyPayment(
        paymentId: 'no-such-payment',
        verifiedBy: 'user-1',
        approve: true,
      );
      expect(result.isLeft(), isTrue);
    });
  });
}
