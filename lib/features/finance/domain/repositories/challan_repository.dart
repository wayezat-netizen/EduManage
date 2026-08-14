/// Repository interface (domain layer) for fee challans. The implementation
/// lives in `data/` — presentation depends on this abstraction, never on
/// Supabase directly.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/fee_challan.dart';
import '../entities/fee_payment.dart';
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
  /// "each installment auto-generates its own challan row"), spacing due dates
  /// a month apart.
  ///
  /// Amounts come from [FeePlan.schedule]: the first challan carries every
  /// non-tuition fee plus the first month's tuition, and each later challan
  /// carries tuition alone. [tuitionDiscountPercent] is the student's
  /// scholarship — scholarships apply to tuition only, so it shrinks the
  /// monthly shares and leaves the joining fees whole.
  ///
  /// Existing installment challans for the same student + plan are replaced,
  /// so re-saving a plan is idempotent.
  Future<Either<Failure, List<FeeChallan>>> generateInstallmentChallans(
    FeePlan plan, {
    double tuitionDiscountPercent,
  });

  /// Edit an existing challan (title / amount / due date) — the audit's
  /// per-row "Edit" action.
  Future<Either<Failure, FeeChallan>> editChallan(FeeChallan challan);

  /// Settle a challan in full — shorthand for [recordPayment] of the whole
  /// outstanding balance, in cash, today.
  Future<Either<Failure, FeeChallan>> markPaid(String challanId);

  // ── Settlement ─────────────────────────────────────────────────────────────

  /// Every receipt ever issued, newest first.
  Future<Either<Failure, List<FeePayment>>> fetchPayments();

  /// Take money against a challan and write the receipt.
  ///
  /// [amount] must be positive and may be *less* than the balance — that is
  /// the point: a school counter takes what the family can pay today. The
  /// challan moves to `partial` and keeps the rest owing. Paying more than the
  /// balance is rejected rather than silently credited, because an
  /// overpayment is a decision someone has to make deliberately.
  Future<Either<Failure, FeePayment>> recordPayment({
    required String challanId,
    required double amount,
    required String method,
    String? note,
    String? proofImageUrl,
    DateTime? paidDate,
  });

  /// Principal / Admin payment verification.
  Future<Either<Failure, FeePayment>> verifyPayment({
    required String paymentId,
    required String verifiedBy,
    required bool approve,
    String? rejectionReason,
  });

  /// Month-end roll-forward: every challan that is past due and still owes
  /// something has its balance moved onto that student's next unpaid challan,
  /// and is closed as `carriedOver`. Students with nothing left to roll into
  /// are left alone — their debt stays visible on the overdue challan.
  ///
  /// Returns the challans that absorbed a balance. Idempotent: running it
  /// twice in the same month does not double-count, because the source
  /// challan is closed as it is rolled.
  Future<Either<Failure, List<FeeChallan>>> carryForwardOverdue({
    DateTime? asOf,
  });

  /// Issue the current month's tuition challan for every student plan that
  /// does not have one yet, so a new month produces bills without anyone
  /// re-running the admission flow. Existing months are never re-issued.
  Future<Either<Failure, List<FeeChallan>>> issueMonthlyChallans({
    required List<FeePlan> studentPlans,
    DateTime? asOf,
  });
}
