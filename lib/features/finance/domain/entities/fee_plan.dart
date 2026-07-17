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
}
