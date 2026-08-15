/// Phase-1 in-memory [ChallanRepository] — canned data, no backend. Lets the
/// Finance UI be built and demoed before Supabase tables/RLS are wired
/// (build_plan §8, Phase 1). Swapped for [ChallanRepositoryImpl] in Phase 2.
library;
import 'package:fpdart/fpdart.dart';

import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/error/failure.dart';
import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/id_sequence.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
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
    // Resume the counter past whatever is already on disk. Starting from the
    // constant would re-mint ids that exist in the box, and the store is keyed
    // by id — the new challan would overwrite the old one.
    _seq = highestSequence(_challans.map((c) => c.id), 'chal-', floor: 100);
    _receiptSeq = highestSequence(
      _payments.map((p) => p.id),
      'pay-',
      floor: 1000,
    );
  }

  final JsonBoxStore<FeeChallan> _store;
  late final List<FeeChallan> _challans;
  late int _seq;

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
  late int _receiptSeq;

  static String _period(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}';

  /// [from] advanced by [months], clamped to the last day of the target month.
  ///
  /// `DateTime(y, m + n, day)` silently rolls overflow forward: a plan created
  /// on 31 January produced `DateTime(2026, 2, 31)` → **3 March**, so
  /// instalments 1 and 2 both landed in March and February was never billed.
  static DateTime _addMonths(DateTime from, int months) {
    final target = DateTime(from.year, from.month + months);
    // Day 0 of the following month is the last day of the target month.
    final lastDay = DateTime(target.year, target.month + 1, 0).day;
    return DateTime(
      target.year,
      target.month,
      from.day < lastDay ? from.day : lastDay,
    );
  }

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
    String? proofImageUrl,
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
    final bool requiresVerification = proofImageUrl != null;
    
    FeeChallan updated = challan;
    if (!requiresVerification) {
      final paidSoFar = double.parse(
        (challan.amountPaid + amount).toStringAsFixed(2),
      );
      updated = challan.copyWith(
        amountPaid: paidSoFar,
        // Settled challans carry the date of the payment that closed them.
        paidDate: paidSoFar >= challan.payable ? when : challan.paidDate,
        status: paidSoFar >= challan.payable
            ? FeeStatus.paid
            : FeeStatus.partial,
      );
      _challans[i] = updated;
      await _store.put(updated);
    }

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
      proofImageUrl: proofImageUrl,
      verificationStatus: requiresVerification ? 'pending' : 'verified',
      balanceAfter: requiresVerification ? challan.balance : updated.balance,
    );
    _payments.add(payment);
    await _paymentStore.put(payment);
    return Right(payment);
  }

  @override
  Future<Either<Failure, FeePayment>> verifyPayment({
    required String paymentId,
    required String verifiedBy,
    required bool approve,
    String? rejectionReason,
  }) async {
    final idx = _payments.indexWhere((p) => p.id == paymentId);
    if (idx == -1) {
      return const Left(ServerFailure('Payment receipt not found.'));
    }

    final existing = _payments[idx];
    final updated = existing.copyWith(
      verificationStatus: approve ? 'verified' : 'rejected',
      verifiedBy: verifiedBy,
      verifiedAt: DateTime.now(),
      rejectionReason: approve ? null : rejectionReason,
    );

    _payments[idx] = updated;
    await _paymentStore.put(updated);

    if (approve) {
      final challanIdx = _challans.indexWhere((c) => c.id == existing.challanId);
      if (challanIdx != -1) {
        final challan = _challans[challanIdx];
        final paidSoFar = double.parse(
          (challan.amountPaid + existing.amount).toStringAsFixed(2),
        );
        final updatedChallan = challan.copyWith(
          amountPaid: paidSoFar,
          paidDate: paidSoFar >= challan.payable ? updated.paidDate : challan.paidDate,
          status: paidSoFar >= challan.payable
              ? FeeStatus.paid
              : FeeStatus.partial,
        );
        _challans[challanIdx] = updatedChallan;
        await _store.put(updatedChallan);

        final finalPayment = updated.copyWith(balanceAfter: updatedChallan.balance);
        _payments[idx] = finalPayment;
        await _paymentStore.put(finalPayment);
        return Right(finalPayment);
      }
    }

    return Right(updated);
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

    // A plan may be opened/saved again after a family has made a payment.
    // Preserve that original schedule rather than silently deleting and
    // recreating challans. The admin can edit a current installment itself.
    final existing = _challans
        .where((c) => c.challanNo?.startsWith('CH-${plan.id}-I') == true)
        .toList()
      ..sort((a, b) => (a.installmentNumber ?? 0).compareTo(b.installmentNumber ?? 0));
    if (existing.isNotEmpty) return Right(existing);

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
          dueDate: _addMonths(now, n),
          status: FeeStatus.pending,
          challanNo: 'CH-${plan.id}-I$n',
          installmentNumber: n,
          feePlanId: plan.id,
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
    // Every student enrolled in the class, taken from the shared roster —
    // the single source of truth for who is in a class.
    //
    // This used to derive its recipients from the EXISTING challans, so a
    // student who had never been billed was silently skipped and a brand-new
    // class reported "No students found for that class" even when it was full.
    final students = <String, String>{};
    for (final cls in roster.seedClasses) {
      if (cls.name != className) continue;
      for (final student in roster.seedRosters()[cls.id] ?? const []) {
        students[student.studentId] = student.studentName;
      }
    }
    // Fall back to anyone already billed under this class name, so a class that
    // is not in the roster (e.g. a renamed or archived one) still re-issues.
    for (final c in _challans) {
      if (c.className == className) {
        students.putIfAbsent(c.studentId, () => c.studentName);
      }
    }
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
