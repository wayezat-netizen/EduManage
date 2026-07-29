/// Concrete [ChallanRepository] backed by Supabase — wraps the data source in
/// [guard] and maps DTOs to domain entities.
///
/// NOTE: this is the Phase-2 (real backend) implementation. Phase 1 wires the
/// in-memory [InMemoryChallanRepository] instead (see `finance_providers.dart`).
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/fee_challan.dart';
import '../../domain/entities/fee_payment.dart';
import '../../domain/entities/fee_plan.dart';
import '../../domain/repositories/challan_repository.dart';
import '../datasources/fee_challan_remote_data_source.dart';

class ChallanRepositoryImpl implements ChallanRepository {
  ChallanRepositoryImpl(this._remote);

  final FeeChallanRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<FeeChallan>>> fetchChallans() => guard(() async {
    final rows = await _remote.fetchAll(size: 200);
    return rows.map((dto) => dto.toEntity()).toList();
  });

  @override
  Future<Either<Failure, FeeChallan>> markPaid(String challanId) =>
      guard(() async {
        final dto = await _remote.update(challanId, {
          'status': FeeStatus.paid,
          'paid_date': DateTime.now().toIso8601String(),
        });
        return dto.toEntity();
      });

  @override
  Future<Either<Failure, List<FeeChallan>>> generateForClass({
    required String className,
    required String title,
    required double amount,
    required DateTime dueDate,
  }) =>
      // Bulk challan generation is inherently multi-row + idempotent, so it
      // belongs in the `generate-challans` Edge Function (build_plan §4C),
      // not a client-side loop. Wired in Phase 4.
      Future.value(
        const Left(
          UnknownFailure(
            'Challan generation runs server-side (generate-challans Edge '
            'Function) — not available from the client build.',
          ),
        ),
      );

  @override
  Future<Either<Failure, List<FeeChallan>>> generateInstallmentChallans(
    FeePlan plan, {
    double tuitionDiscountPercent = 0,
  }) =>
      // Same rationale as [generateForClass] — multi-row, idempotent, and
      // triggered by a fee-plan save. Runs in the `generate-challans` Edge
      // Function (build_plan §4C), not a client-side loop.
      Future.value(
        const Left(
          UnknownFailure(
            'Installment challan generation runs server-side '
            '(generate-challans Edge Function) — not available from the '
            'client build.',
          ),
        ),
      );

  // ── Settlement (Phase 2 lands these server-side) ───────────────────────────
  //
  // Recording money and rolling debt forward are ledger writes: they must be
  // transactional and auditable, so they belong in Postgres (a
  // `record-payment` RPC and a month-end job), not in a client that can be
  // closed mid-write.

  static Left<Failure, T> _serverSide<T>(String what) => Left(
    UnknownFailure(
      '$what runs server-side — not available from the client build.',
    ),
  );

  @override
  Future<Either<Failure, List<FeePayment>>> fetchPayments() =>
      Future.value(_serverSide('Payment history'));

  @override
  Future<Either<Failure, FeePayment>> recordPayment({
    required String challanId,
    required double amount,
    required String method,
    String? note,
    DateTime? paidDate,
  }) => Future.value(_serverSide('Recording a payment'));

  @override
  Future<Either<Failure, List<FeeChallan>>> carryForwardOverdue({
    DateTime? asOf,
  }) => Future.value(_serverSide('Carrying arrears forward'));

  @override
  Future<Either<Failure, List<FeeChallan>>> issueMonthlyChallans({
    required List<FeePlan> studentPlans,
    DateTime? asOf,
  }) => Future.value(_serverSide('Issuing the monthly challan run'));

  @override
  Future<Either<Failure, FeeChallan>> editChallan(FeeChallan challan) =>
      guard(() async {
        final dto = await _remote.update(challan.id, {
          'title': challan.title,
          'amount': challan.amount,
          'due_date': challan.dueDate.toIso8601String(),
        });
        return dto.toEntity();
      });
}
