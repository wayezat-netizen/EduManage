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
    FeePlan plan,
  ) =>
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
