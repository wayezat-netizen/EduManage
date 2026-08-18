import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/constants/app_constants.dart';

part 'fee_challan.freezed.dart';

@freezed
class FeeChallan with _$FeeChallan {
  const FeeChallan._();

  const factory FeeChallan({
    required String id,
    required String schoolId,
    required String studentId,
    required String studentName,
    required String className,
    required String title,
    required double amount,
    required DateTime issueDate,
    required DateTime dueDate,
    required String status,
    DateTime? paidDate,
    String? challanNo,
    int? installmentNumber,
    String? feePlanId,

    // ---- Printed challan details (used by the PDF renderer) -----------------
    String? contactNo,
    String? guardianCnic,
    String? schoolAccountNo,
    String? footerNote,

    // ---- Settlement (audit §5 "Challan lifecycle") --------------------------
    /// Total received against this challan so far. A school counter takes part
    /// payments, so settlement is a running figure, not a boolean.
    @Default(0) double amountPaid,

    /// Unpaid balance carried in from an earlier challan. Real schools roll a
    /// shortfall onto the next month's bill rather than leaving two live
    /// challans competing for the same rupees.
    @Default(0) double arrears,

    /// Set on the challan whose balance was rolled forward, pointing at the
    /// challan that absorbed it — so the trail is followable in both
    /// directions.
    String? carriedToChallanId,

    /// The billing month this challan covers, as `yyyy-MM`. Month-end runs use
    /// it to tell "already issued" from "needs issuing".
    String? billingPeriod,
  }) = _FeeChallan;

  /// The reference to print on the challan card and PDF. Falls back to the
  /// raw id when no challan number was issued — never a fixed-width slice of
  /// it, because locally generated ids ("chal-7") are shorter than that.
  String get shortRef => challanNo ?? id;

  /// What is actually owed on this challan: its own amount plus anything
  /// rolled forward from a previous one.
  double get payable => amount + arrears;

  /// Money recorded against this challan.
  ///
  /// Rows created before per-payment records existed — and the seeded demo
  /// data — carry `status: paid` with no [amountPaid]. Reading those as
  /// nothing-collected would silently understate every historical report, so
  /// a challan flagged paid counts as settled in full.
  double get received =>
      amountPaid > 0 ? amountPaid : (status == FeeStatus.paid ? payable : 0);

  /// Still outstanding. Never negative — an overpayment is credited, not owed.
  double get balance {
    final b = payable - received;
    return b < 0 ? 0 : double.parse(b.toStringAsFixed(2));
  }

  bool get isSettled => balance <= 0;

  /// Money has been received, but not all of it.
  bool get isPartiallyPaid => received > 0 && !isSettled;

  /// True once the due date has passed and the challan is still unpaid.
  /// A challan whose balance was carried forward is closed, not overdue —
  /// chasing it would double-count the same debt.
  bool get isOverdue =>
      status != FeeStatus.paid &&
      status != FeeStatus.carriedOver &&
      !isSettled &&
      dueDate.isBefore(DateTime.now());

  /// The status this challan should carry given what has been received.
  String get settlementStatus {
    if (status == FeeStatus.carriedOver) return FeeStatus.carriedOver;
    if (isSettled) return FeeStatus.paid;
    if (isPartiallyPaid) return FeeStatus.partial;
    return isOverdue ? FeeStatus.overdue : FeeStatus.pending;
  }

  String get issueDateFormatted =>
      '${issueDate.day.toString().padLeft(2, '0')}-'
      '${issueDate.month.toString().padLeft(2, '0')}-'
      '${issueDate.year}';
}
