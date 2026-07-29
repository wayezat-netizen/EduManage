/// Domain entity — a fee plan: the schedule of fee amounts that apply either to
/// a whole class (a default) or to a single student (an override). Audit §B.4
/// documents this as genuinely two-tier, so one entity carries both via
/// [scope] rather than forking a class-plan and a student-plan type.
///
/// Pure Dart: no Flutter, no Supabase. The eight recurring fee categories plus
/// [lateFee] are flattened here (they map to `FeeCategoryData` in the UI layer);
/// [increaseFeePercent] is class-plan-only and [installments] student-plan-only.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'fee_plan.freezed.dart';

/// Which tier a [FeePlan] sits at (audit §B.4 "FeePlan hierarchy — two-tier").
enum PlanScope {
  /// A per-ClassSection default (carries "Increase in Fee %").
  classPlan,

  /// A per-student override (carries "No. of Installments").
  studentPlan,
}

@freezed
class FeePlan with _$FeePlan {
  const FeePlan._();

  const factory FeePlan({
    required String id,
    required String schoolId,
    required PlanScope scope,
    required String className,
    // Present depending on [scope]: class plans carry [classId] only; student
    // plans carry [studentId] + [studentName].
    String? classId,
    String? studentId,
    String? studentName,
    // ── Fee categories (audit §B.4) ────────────────────────────────────────
    @Default(0) double admission,
    @Default(0) double annual,
    @Default(0) double security,
    @Default(0) double tuition,
    @Default(0) double lab,
    @Default(0) double sport,
    @Default(0) double exam,
    @Default(0) double other,

    /// Late fee / fine — audit Part-E decision 6 (the reference site had none).
    @Default(0) double lateFee,

    /// Class-plan only: annual fee escalation, per audit §B.4's unique field.
    double? increaseFeePercent,

    /// Student-plan only: number of installments the plan is split into.
    int? installments,
  }) = _FeePlan;

  /// Sum of the eight recurring categories (late fee excluded — it's a fine,
  /// not part of the standing fee).
  double get baseTotal =>
      admission + annual + security + tuition + lab + sport + exam + other;

  /// Everything except tuition: the one-off / annual charges a family settles
  /// when the student joins, rather than month by month.
  double get oneTimeTotal => baseTotal - tuition;

  /// How the plan is actually billed (see [InstallmentSchedule]).
  ///
  /// [tuitionDiscountPercent] is a scholarship — scholarships apply to tuition
  /// only, so the discount reduces the tuition pot and never the joining fees.
  InstallmentSchedule schedule({double tuitionDiscountPercent = 0}) =>
      InstallmentSchedule.from(
        oneTime: oneTimeTotal,
        tuition: tuition,
        count: (installments ?? 1).clamp(1, 60),
        tuitionDiscountPercent: tuitionDiscountPercent.clamp(0, 100),
      );
}

/// The real-world billing shape for a student plan:
///
/// * **First challan** — every non-tuition fee (admission, annual, security,
///   lab, sport, exam, other) *plus* the first month's share of tuition.
/// * **Every later challan** — that month's tuition share, nothing else.
///
/// A scholarship discounts tuition only, so it shrinks each tuition share
/// evenly and leaves the joining fees untouched. Rounding is absorbed by the
/// final instalment, so the challans always sum to the payable total exactly.
class InstallmentSchedule {
  const InstallmentSchedule({
    required this.oneTime,
    required this.tuitionGross,
    required this.tuitionDiscount,
    required this.amounts,
  });

  factory InstallmentSchedule.from({
    required double oneTime,
    required double tuition,
    required int count,
    required double tuitionDiscountPercent,
  }) {
    final n = count < 1 ? 1 : count;
    final discount = tuition * tuitionDiscountPercent / 100;
    final payableTuition = tuition - discount;
    final perMonth = payableTuition / n;

    final amounts = <double>[];
    var running = 0.0;
    for (var i = 0; i < n; i++) {
      // The last instalment takes whatever rounding left behind, so the
      // schedule sums to the payable total to the paisa.
      final share = i == n - 1
          ? double.parse((payableTuition - running).toStringAsFixed(2))
          : double.parse(perMonth.toStringAsFixed(2));
      running += share;
      amounts.add(
        i == 0 ? double.parse((oneTime + share).toStringAsFixed(2)) : share,
      );
    }
    return InstallmentSchedule(
      oneTime: oneTime,
      tuitionGross: tuition,
      tuitionDiscount: discount,
      amounts: amounts,
    );
  }

  /// Non-tuition fees, all billed on the first challan.
  final double oneTime;

  /// Tuition before any scholarship.
  final double tuitionGross;

  /// The scholarship amount taken off tuition.
  final double tuitionDiscount;

  /// One amount per challan, in order. `amounts.first` is the joining challan.
  final List<double> amounts;

  int get count => amounts.length;

  double get tuitionPayable => tuitionGross - tuitionDiscount;

  /// What the family pays across the whole plan.
  double get total => oneTime + tuitionPayable;

  /// The recurring monthly amount (every challan after the first).
  double get perMonthTuition => amounts.length > 1 ? amounts[1] : 0;
}
