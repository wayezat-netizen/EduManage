/// Supabase-backed [ChallanRepository]. Presentation layer is untouched —
/// it only ever depended on the domain interface.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/fee_challan.dart';
import '../../domain/entities/fee_payment.dart';
import '../../domain/entities/fee_plan.dart';
import '../../domain/repositories/challan_repository.dart';
import '../datasources/fee_challan_remote_data_source.dart';

class ChallanRepositoryImpl implements ChallanRepository {
  ChallanRepositoryImpl(this._ds);
  final FeeChallanRemoteDataSource _ds;

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<FeeChallan>>> fetchChallans() =>
      _guard(() => _ds.fetchChallans());

  @override
  Future<Either<Failure, List<FeePayment>>> fetchPayments() =>
      _guard(() => _ds.fetchPayments());

  @override
  Future<Either<Failure, FeeChallan>> editChallan(FeeChallan challan) =>
      _guard(
        () => _ds.updateChallan(challan.id, {
          'title': challan.title,
          'amount': challan.amount,
          'due_date': challan.dueDate.toIso8601String().substring(0, 10),
        }),
      );

  /// The challan a write is about, or a message naming the id that is gone.
  /// A bare `firstWhere` threw an opaque `Bad state: No element` when the row
  /// had been deleted (or is hidden by RLS) between listing and acting.
  FeeChallan _require(List<FeeChallan> challans, String challanId) {
    final match = challans.where((x) => x.id == challanId);
    if (match.isEmpty) {
      throw Exception('Challan $challanId no longer exists.');
    }
    return match.first;
  }

  @override
  Future<Either<Failure, FeeChallan>> markPaid(String challanId) =>
      _guard(() async {
        final challans = await _ds.fetchChallans();
        final c = _require(challans, challanId);
        await _ds.recordPayment(
          challanId: challanId,
          studentId: c.studentId,
          schoolId: c.schoolId,
          amount: c.balance,
          method: 'cash',
        );
        final updated = await _ds.fetchChallans();
        return _require(updated, challanId);
      });

  @override
  Future<Either<Failure, FeePayment>> recordPayment({
    required String challanId,
    required double amount,
    required String method,
    String? note,
    String? proofImageUrl,
    DateTime? paidDate,
  }) => _guard(() async {
    final challans = await _ds.fetchChallans();
    final c = _require(challans, challanId);
    if (amount > c.balance) {
      throw Exception('Payment exceeds outstanding balance');
    }
    return _ds.recordPayment(
      challanId: challanId,
      studentId: c.studentId,
      schoolId: c.schoolId,
      amount: amount,
      method: method,
      note: note,
      proofImageUrl: proofImageUrl,
      paidDate: paidDate,
    );
  });

  @override
  Future<Either<Failure, FeePayment>> verifyPayment({
    required String paymentId,
    required String verifiedBy,
    required bool approve,
    String? rejectionReason,
  }) => _guard(() async {
    // Was a bare `copyWith` that never reached the database, so a principal's
    // decision disappeared on the next refresh.
    return _ds.updatePayment(paymentId, {
      'verification_status': approve ? 'verified' : 'rejected',
      'verified_by': verifiedBy,
      'verified_at': DateTime.now().toIso8601String(),
      'rejection_reason': approve ? null : rejectionReason,
    });
  });

  @override
  Future<Either<Failure, List<FeeChallan>>> generateForClass({
    required String className,
    required String title,
    required double amount,
    required DateTime dueDate,
  }) => _guard(() async {
    final students = await _ds.fetchStudentsInClass(className);
    if (students.isEmpty) {
      throw Exception(
        'Class "$className" exists but has no students assigned to it — '
        'check the class roster before generating challans.',
      );
    }
    final created = <FeeChallan>[];
    for (final s in students) {
      final row = await _ds.insertChallan({
        'school_id': s['school_id'], // falls back to trigger/default if absent
        'student_id': s['id'],
        'title': title,
        'amount': amount,
        'issue_date': DateTime.now().toIso8601String().substring(0, 10),
        'due_date': dueDate.toIso8601String().substring(0, 10),
        'status': FeeStatus.pending,
        'challan_no': 'CH-${DateTime.now().millisecondsSinceEpoch}-${s['id'].toString().substring(0, 4)}',
      });
      created.add(row);
    }
    return created;
  });

  @override
  Future<Either<Failure, List<FeeChallan>>> generateInstallmentChallans(
    FeePlan plan, {
    double tuitionDiscountPercent = 0,
  }) => _guard(() async {
    if (plan.studentId == null) {
      throw Exception('Plan has no student — only student plans bill.');
    }
    // Never rebuild an already-issued schedule. A parent may have paid or
    // partially paid one installment; deleting/replacing it would rewrite the
    // original billing history. Edits apply to an individual current challan
    // and are audit-logged by the database trigger instead.
    final existing = (await _ds.fetchChallans())
        .where((c) => c.feePlanId == plan.id && c.installmentNumber != null)
        .toList()
      ..sort((a, b) => (a.installmentNumber ?? 0).compareTo(b.installmentNumber ?? 0));
    if (existing.isNotEmpty) return existing;

    final schedule = plan.schedule(tuitionDiscountPercent: tuitionDiscountPercent);
    final created = <FeeChallan>[];
    var due = DateTime.now();
    for (var i = 0; i < schedule.count; i++) {
      final row = await _ds.insertChallan({
        'school_id': plan.schoolId,
        'student_id': plan.studentId,
        'fee_plan_id': plan.id,
        'title': i == 0 ? 'Admission + Tuition — Installment 1' : 'Tuition — Installment ${i + 1}',
        'amount': schedule.amounts[i],
        'issue_date': DateTime.now().toIso8601String().substring(0, 10),
        'due_date': due.toIso8601String().substring(0, 10),
        'status': FeeStatus.pending,
        'installment_number': i + 1,
        'billing_period':
            '${due.year}-${due.month.toString().padLeft(2, '0')}',
      });
      created.add(row);
      due = DateTime(due.year, due.month + 1, due.day);
    }
    return created;
  });

  @override
  Future<Either<Failure, List<FeeChallan>>> carryForwardOverdue({
    DateTime? asOf,
  }) => _guard(() async {
    final now = asOf ?? DateTime.now();
    final all = await _ds.fetchChallans();

    final overdue = all.where(
      (c) =>
          c.status != FeeStatus.paid &&
          c.status != FeeStatus.carriedOver &&
          !c.isSettled &&
          c.dueDate.isBefore(now),
    );

    final touched = <FeeChallan>[];
    for (final source in overdue) {
      // Next unpaid challan for the same student, due after `now`.
      final candidates =
          all
              .where(
                (c) =>
                    c.studentId == source.studentId &&
                    c.id != source.id &&
                    c.status == FeeStatus.pending &&
                    c.dueDate.isAfter(now),
              )
              .toList()
            ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

      if (candidates.isEmpty) continue; // nothing to roll into — leave as is

      final target = candidates.first;
      final updatedTarget = await _ds.updateChallan(target.id, {
        'arrears': target.arrears + source.balance,
      });
      await _ds.updateChallan(source.id, {
        'status': FeeStatus.carriedOver,
        'carried_to_challan_id': target.id,
      });
      touched.add(updatedTarget);
    }
    return touched;
  });

  @override
  Future<Either<Failure, List<FeeChallan>>> issueMonthlyChallans({
    required List<FeePlan> studentPlans,
    DateTime? asOf,
  }) => _guard(() async {
    final now = asOf ?? DateTime.now();
    final period = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final existing = await _ds.fetchChallans();
    final alreadyIssued = existing
        .where((c) => c.billingPeriod == period)
        .map((c) => c.studentId)
        .toSet();

    final created = <FeeChallan>[];
    for (final plan in studentPlans) {
      if (plan.studentId == null || plan.tuition <= 0) continue;
      if (alreadyIssued.contains(plan.studentId)) continue;

      final schedule = plan.schedule();
      final row = await _ds.insertChallan({
        'school_id': plan.schoolId,
        'student_id': plan.studentId,
        'fee_plan_id': plan.id,
        'title': 'Tuition Fee — $period',
        'amount': schedule.perMonthTuition,
        'issue_date': now.toIso8601String().substring(0, 10),
        'due_date': DateTime(now.year, now.month, now.day + 14)
            .toIso8601String()
            .substring(0, 10),
        'status': FeeStatus.pending,
        'billing_period': period,
      });
      created.add(row);
    }
    return created;
  });
}
