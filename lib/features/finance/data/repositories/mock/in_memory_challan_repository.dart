/// Phase-1 in-memory [ChallanRepository] — canned data, no backend. Lets the
/// Finance UI be built and demoed before Supabase tables/RLS are wired
/// (build_plan §8, Phase 1). Swapped for [ChallanRepositoryImpl] in Phase 2.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/error/failure.dart';
import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../domain/entities/fee_challan.dart';
import '../../../domain/entities/fee_payment.dart';
import '../../../domain/entities/fee_plan.dart';
import '../../../domain/repositories/challan_repository.dart';
import '../../persistence/finance_json.dart';
import 'mock_finance_data.dart';

class InMemoryChallanRepository implements ChallanRepository {
  InMemoryChallanRepository()
    : _store = JsonBoxStore<FeeChallan>(
        HiveBoxes.challans,
        encode: challanToJson,
        decode: challanFromJson,
        idOf: (c) => c.id,
      ) {
    if (_store.isEmpty) {
      _challans = seedChallans();
      _store.putAll(_challans);
    } else {
      _challans = _store.readAll();
    }
  }

  final JsonBoxStore<FeeChallan> _store;
  late final List<FeeChallan> _challans;
  var _seq = 100;

  /// Receipts. Separate box: a challan is a demand, a payment is a fact, and
  /// the two have different lifetimes (a challan can be edited; a receipt
  /// never is).
  final _paymentStore = JsonBoxStore<FeePayment>(
    HiveBoxes.feePayments,
    encode: paymentToJson,
    decode: paymentFromJson,
    idOf: (p) => p.id,
  );
  late final List<FeePayment> _payments = _paymentStore.readAll();
  var _receiptSeq = 1000;

  static String _period(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}';

  @override
  Future<Either<Failure, List<FeeChallan>>> fetchChallans() async =>
      Right(List.unmodifiable(_challans));

  @override
  Future<Either<Failure, List<FeePayment>>> fetchPayments() async {
    final sorted = [..._payments]
      ..sort((a, b) => b.paidDate.compareTo(a.paidDate));
    return Right(List.unmodifiable(sorted));
  }

  @override
  Future<Either<Failure, FeeChallan>> markPaid(String challanId) async {
    final i = _challans.indexWhere((c) => c.id == challanId);
    if (i == -1) return const Left(ServerFailure('Challan not found.'));
    final balance = _challans[i].balance;
    if (balance <= 0) return Right(_challans[i]);
    final res = await recordPayment(
      challanId: challanId,
      amount: balance,
      method: PaymentMethod.cash,
    );
    return res.map(
      (_) => _challans.firstWhere((c) => c.id == challanId),
    );
  }

  @override
  Future<Either<Failure, FeePayment>> recordPayment({
    required String challanId,
    required double amount,
    required String method,
    String? note,
    DateTime? paidDate,
  }) async {
    final i = _challans.indexWhere((c) => c.id == challanId);
    if (i == -1) return const Left(ServerFailure('Challan not found.'));
    final challan = _challans[i];

    if (amount <= 0) {
      return const Left(ValidationFailure('Enter an amount greater than zero.'));
    }
    if (challan.balance <= 0) {
      return const Left(
        ValidationFailure('This challan is already settled.'),
      );
    }
    // Rounded compare: 0.005 of float drift must not block a full settlement.
    if (double.parse(amount.toStringAsFixed(2)) > challan.balance) {
      return Left(
        ValidationFailure(
          'That is more than the outstanding balance '
          '(${challan.balance.toStringAsFixed(2)}).',
        ),
      );
    }

    final when = paidDate ?? DateTime.now();
    final paidSoFar = double.parse(
      (challan.amountPaid + amount).toStringAsFixed(2),
    );
    final updated = challan.copyWith(
      amountPaid: paidSoFar,
      // Settled challans carry the date of the payment that closed them.
      paidDate: paidSoFar >= challan.payable ? when : challan.paidDate,
      status: paidSoFar >= challan.payable
          ? FeeStatus.paid
          : FeeStatus.partial,
    );
    _challans[i] = updated;
    await _store.put(updated);

    _receiptSeq++;
    final payment = FeePayment(
      id: 'pay-$_receiptSeq',
      schoolId: challan.schoolId,
      challanId: challan.id,
      studentId: challan.studentId,
      studentName: challan.studentName,
      className: challan.className,
      amount: double.parse(amount.toStringAsFixed(2)),
      paidDate: when,
      method: method,
      receiptNo: 'RCPT-$_receiptSeq',
      note: note,
      balanceAfter: updated.balance,
    );
    _payments.add(payment);
    await _paymentStore.put(payment);
    return Right(payment);
  }

  @override
  Future<Either<Failure, List<FeeChallan>>> carryForwardOverdue({
    DateTime? asOf,
  }) async {
    final now = asOf ?? DateTime.now();
    final absorbed = <FeeChallan>[];

    // Oldest debt first, so a student with two overdue challans rolls them up
    // in order rather than leapfrogging.
    final stale =
        _challans
            .where(
              (c) =>
                  c.status != FeeStatus.carriedOver &&
                  !c.isSettled &&
                  c.dueDate.isBefore(now),
            )
            .toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    for (final source in stale) {
      // Re-read: an earlier iteration may already have topped this one up.
      final si = _challans.indexWhere((c) => c.id == source.id);
      final current = _challans[si];
      if (current.isSettled || current.status == FeeStatus.carriedOver) {
        continue;
      }

      // The next live challan for this student, by due date.
      final targets =
          _challans
              .where(
                (c) =>
                    c.studentId == current.studentId &&
                    c.id != current.id &&
                    c.status != FeeStatus.carriedOver &&
                    !c.isSettled &&
                    !c.dueDate.isBefore(current.dueDate),
              )
              .toList()
            ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
      if (targets.isEmpty) continue; // nothing to roll into — leave it overdue

      final target = targets.first;
      final ti = _challans.indexWhere((c) => c.id == target.id);
      final movedAmount = current.balance;

      final newTarget = _challans[ti].copyWith(
        arrears: double.parse(
          (_challans[ti].arrears + movedAmount).toStringAsFixed(2),
        ),
      );
      // The source is closed, not "paid": the money never arrived, the debt
      // simply moved. Its receipts stay attached to it.
      final newSource = current.copyWith(
        status: FeeStatus.carriedOver,
        carriedToChallanId: newTarget.id,
      );

      _challans[ti] = newTarget;
      _challans[si] = newSource;
      await _store.put(newTarget);
      await _store.put(newSource);
      absorbed.add(newTarget);
    }
    return Right(absorbed);
  }

  @override
  Future<Either<Failure, List<FeeChallan>>> issueMonthlyChallans({
    required List<FeePlan> studentPlans,
    DateTime? asOf,
  }) async {
    final now = asOf ?? DateTime.now();
    final period = _period(now);
    final created = <FeeChallan>[];

    for (final plan in studentPlans) {
      final studentId = plan.studentId;
      final studentName = plan.studentName;
      if (studentId == null || studentName == null) continue;
      if (plan.tuition <= 0) continue;

      // Already billed for this month? Then this is a re-run, not a new month.
      final alreadyIssued = _challans.any(
        (c) =>
            c.studentId == studentId &&
            (c.billingPeriod == period ||
                (c.billingPeriod == null &&
                    c.dueDate.year == now.year &&
                    c.dueDate.month == now.month)),
      );
      if (alreadyIssued) continue;

      final schedule = plan.schedule();
      // A monthly bill is tuition only — joining fees were settled at
      // admission and are never re-charged.
      final amount = schedule.count > 1
          ? schedule.perMonthTuition
          : schedule.tuitionPayable;
      if (amount <= 0) continue;

      _seq++;
      final challan = FeeChallan(
        id: 'chal-$_seq',
        schoolId: plan.schoolId,
        studentId: studentId,
        studentName: studentName,
        className: plan.className,
        title: 'Tuition Fee — $period',
        amount: amount,
        issueDate: now,
        dueDate: DateTime(now.year, now.month, 10),
        status: FeeStatus.pending,
        challanNo: 'CH-${plan.id}-$period',
        billingPeriod: period,
      );
      _challans.add(challan);
      await _store.put(challan);
      created.add(challan);
    }
    return Right(created);
  }

  @override
  Future<Either<Failure, FeeChallan>> editChallan(FeeChallan challan) async {
    final i = _challans.indexWhere((c) => c.id == challan.id);
    if (i == -1) {
      return const Left(ServerFailure('Challan not found.'));
    }
    _challans[i] = challan;
    await _store.put(challan);
    return Right(challan);
  }

  @override
  Future<Either<Failure, List<FeeChallan>>> generateInstallmentChallans(
    FeePlan plan, {
    double tuitionDiscountPercent = 0,
  }) async {
    final studentId = plan.studentId;
    final studentName = plan.studentName;
    if (studentId == null || studentName == null) {
      return const Left(
        ValidationFailure('Installment challans need a student fee plan.'),
      );
    }
    if (plan.baseTotal <= 0) {
      return const Left(
        ValidationFailure('Fee plan total must be greater than zero.'),
      );
    }
    // The real billing shape, owned by the domain: challan 1 carries the
    // joining fees plus the first month's tuition, later challans carry
    // tuition alone. See [FeePlan.schedule].
    final schedule = plan.schedule(
      tuitionDiscountPercent: tuitionDiscountPercent,
    );
    final count = schedule.count;
    final title = 'Fee Plan — ${plan.className}';

    // Idempotent re-issue: drop any prior installment challans for this
    // student + plan before re-creating them. Matched on the title *prefix*,
    // since each installment now carries its own suffix.
    final removedIds = [
      for (final c in _challans)
        if (c.studentId == studentId &&
            c.title.startsWith(title) &&
            c.installmentNumber != null)
          c.id,
    ];
    _challans.removeWhere((c) => removedIds.contains(c.id));
    for (final id in removedIds) {
      await _store.delete(id);
    }

    final now = DateTime.now();
    final created = <FeeChallan>[];
    for (var n = 1; n <= count; n++) {
      _seq++;
      created.add(
        FeeChallan(
          id: 'chal-$_seq',
          schoolId: plan.schoolId,
          studentId: studentId,
          studentName: studentName,
          className: plan.className,
          // The joining challan is a different animal from the monthly ones,
          // and a family reading their challan list should see that.
          title: n == 1 && schedule.oneTime > 0
              ? '$title — Joining + Tuition (1/$count)'
              : '$title — Tuition ($n/$count)',
          amount: schedule.amounts[n - 1],
          issueDate: now,
          dueDate: DateTime(now.year, now.month + n, now.day),
          status: FeeStatus.pending,
          challanNo: 'CH-${plan.id}-I$n',
          installmentNumber: n,
        ),
      );
    }
    _challans.addAll(created);
    await _store.putAll(created);
    return Right(created);
  }

  @override
  Future<Either<Failure, List<FeeChallan>>> generateForClass({
    required String className,
    required String title,
    required double amount,
    required DateTime dueDate,
  }) async {
    // Re-issue for every distinct student currently seen in the target class.
    final students = {
      for (final c in _challans)
        if (c.className == className) c.studentId: c.studentName,
    };
    if (students.isEmpty) {
      return const Left(ValidationFailure('No students found for that class.'));
    }
    final created = <FeeChallan>[];
    students.forEach((studentId, studentName) {
      _seq++;
      created.add(
        FeeChallan(
          id: 'chal-$_seq',
          schoolId: 'demo-school',
          studentId: studentId,
          studentName: studentName,
          className: className,
          title: title,
          amount: amount,
          issueDate: DateTime.now(),
          dueDate: dueDate,
          status: FeeStatus.pending,
        ),
      );
    });
    _challans.addAll(created);
    await _store.putAll(created);
    return Right(created);
  }
}
