/// Repository interface (domain layer) for fee challans. The implementation
/// lives in `data/` — presentation depends on this abstraction, never on
/// Supabase directly.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/fee_challan.dart';
import '../entities/fee_plan.dart';

abstract class ChallanRepository {
  /// All challans visible to the current user (RLS-scoped to the school).
  Future<Either<Failure, List<FeeChallan>>> fetchChallans();

  /// Bulk-generate challans for a class/fee-plan. In Phase 1 this is a mock;
  /// it migrates to the idempotent `generate-challans` Edge Function later
  /// (build_plan §4C).
  Future<Either<Failure, List<FeeChallan>>> generateForClass({
    required String className,
    required String title,
    required double amount,
    required DateTime dueDate,
  });

  /// Generate one challan per installment of a student [plan] (audit §B.4:
  /// "each installment auto-generates its own challan row"). Splits
  /// [FeePlan.baseTotal] across [FeePlan.installments] (default 1), spacing due
  /// dates a month apart. Existing installment challans for the same student +
  /// plan title are replaced so re-saving a plan is idempotent.
  Future<Either<Failure, List<FeeChallan>>> generateInstallmentChallans(
    FeePlan plan,
  );

  /// Edit an existing challan (title / amount / due date) — the audit's
  /// per-row "Edit" action.
  Future<Either<Failure, FeeChallan>> editChallan(FeeChallan challan);

  /// Mark a single challan as paid.
  Future<Either<Failure, FeeChallan>> markPaid(String challanId);
}
