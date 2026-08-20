/// The printable fee voucher: a [FeeChallan] resolved against the student
/// record and the fee plan it was billed from.
///
/// Why this exists: the voucher's fee-detail block used to be built by string
/// matching on the challan title (`title.contains('Tuition')`) with every other
/// category hardcoded to `-`. That printed a breakdown that was not the
/// school's actual fee structure. The breakdown belongs to the [FeePlan] the
/// challan was generated from, so it is resolved here, once, and both the
/// on-screen voucher and the PDF render the same lines.
///
/// Pure Dart: no Flutter, no Supabase.
library;

import 'fee_challan.dart';
import 'fee_plan.dart';

/// One printed line of the fee-detail block.
class FeeVoucherLine {
  const FeeVoucherLine(this.label, this.amount);

  final String label;
  final double amount;
}

class FeeVoucher {
  const FeeVoucher._({
    required this.challan,
    required this.lines,
    required this.grNo,
    required this.fatherName,
    required this.sectionName,
    required this.rollNo,
    required this.lateFee,
    required this.hasPlan,
  });

  /// Builds a voucher.
  ///
  /// [plan] is the fee plan the challan was billed from — the student's own
  /// override when there is one, otherwise the class default. When no plan can
  /// be found the voucher falls back to the challan's own title and amount as a
  /// single line: one honest line beats a fabricated breakdown.
  ///
  /// [tuitionDiscountPercent] is the student's approved scholarship. It applies
  /// to tuition only, exactly as [FeePlan.schedule] models it, so the printed
  /// month fee matches what was actually billed.
  factory FeeVoucher.from({
    required FeeChallan challan,
    FeePlan? plan,
    String? grNo,
    String? fatherName,
    String? sectionName,
    String? rollNo,
    double tuitionDiscountPercent = 0,
  }) {
    final lines = _lines(challan, plan, tuitionDiscountPercent);
    return FeeVoucher._(
      challan: challan,
      lines: lines,
      grNo: _clean(grNo),
      fatherName: _clean(fatherName),
      sectionName: _clean(sectionName),
      rollNo: _clean(rollNo),
      lateFee: plan?.lateFee ?? 0,
      hasPlan: plan != null,
    );
  }

  final FeeChallan challan;

  /// The fee-detail rows, in the order the printed voucher lists them. Only
  /// categories the plan actually charges appear — a school that has no lab fee
  /// gets no lab line rather than a line reading `-`.
  final List<FeeVoucherLine> lines;

  final String grNo;
  final String fatherName;
  final String sectionName;
  final String rollNo;

  /// The plan's late fee / fine, charged when payment lands after the due date.
  final double lateFee;

  /// False when no fee plan could be resolved, so the caller can say the
  /// breakdown is the challan total rather than implying a full structure.
  final bool hasPlan;

  static String _clean(String? v) => (v ?? '').trim();

  /// The fee lines added up — what this voucher bills before arrears and
  /// anything already received.
  double get subTotal =>
      lines.fold<double>(0, (sum, l) => sum + l.amount);

  double get arrears => challan.arrears;
  double get received => challan.received;

  /// What is payable on or before the due date.
  double get totalAmount => challan.balance;

  /// What is payable once the due date has passed.
  double get afterDueDate => totalAmount + lateFee;

  /// The month this voucher covers, e.g. `2026-08`, or null when the challan
  /// carries no billing period.
  String? get billingPeriod => challan.billingPeriod;

  static List<FeeVoucherLine> _lines(
    FeeChallan challan,
    FeePlan? plan,
    double tuitionDiscountPercent,
  ) {
    if (plan == null) {
      return [FeeVoucherLine(challan.title, challan.amount)];
    }

    final schedule = plan.schedule(
      tuitionDiscountPercent: tuitionDiscountPercent,
    );
    // Installments are 1-based on the challan. A plan billed in one go, or a
    // challan with no installment number, is treated as the joining challan —
    // which is the one that carries the non-tuition fees.
    final n = challan.installmentNumber ?? 1;
    final isJoining = n <= 1;

    final monthFee = isJoining
        ? (schedule.amounts.isEmpty ? 0.0 : schedule.amounts.first - schedule.oneTime)
        : (n - 1 < schedule.amounts.length
              ? schedule.amounts[n - 1]
              : schedule.perMonthTuition);

    final out = <FeeVoucherLine>[];
    if (isJoining) {
      // The one-time / annual charges, in the order the printed sheet lists
      // them. Zero-value categories are left off rather than printed empty.
      for (final (label, amount) in <(String, double)>[
        ('Admission', plan.admission),
        ('Registration', plan.security),
        ('Annual', plan.annual),
        ('Lab', plan.lab),
        ('Sports', plan.sport),
        ('Exam', plan.exam),
        ('Other Fee', plan.other),
      ]) {
        if (amount > 0) out.add(FeeVoucherLine(label, amount));
      }
    }
    if (monthFee > 0) {
      out.add(FeeVoucherLine('Month Fee', _round(monthFee)));
    }
    if (schedule.tuitionDiscount > 0 && isJoining) {
      out.add(
        FeeVoucherLine('Scholarship / Discount', -_round(schedule.tuitionDiscount)),
      );
    }
    // A plan that charges nothing at all this cycle still needs a line, or the
    // voucher would print an empty table over a non-zero total.
    if (out.isEmpty) out.add(FeeVoucherLine(challan.title, challan.amount));
    return out;
  }

  static double _round(double v) => double.parse(v.toStringAsFixed(2));
}

/// Picks the plan a challan was billed from: the student's own override when
/// one exists, otherwise the class default. Returns null when neither is on
/// file, which the voucher renders honestly rather than inventing categories.
FeePlan? resolveVoucherPlan({
  required FeeChallan challan,
  required List<FeePlan> studentPlans,
  required List<FeePlan> classPlans,
}) {
  for (final p in studentPlans) {
    if (p.id == challan.feePlanId) return p;
  }
  for (final p in studentPlans) {
    if (p.studentId == challan.studentId) return p;
  }
  for (final p in classPlans) {
    if (p.id == challan.feePlanId) return p;
  }
  for (final p in classPlans) {
    if (p.className == challan.className) return p;
  }
  return null;
}
