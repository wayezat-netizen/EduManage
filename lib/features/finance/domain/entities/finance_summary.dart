/// Domain value object — the aggregated finance KPIs shown on the Finance
/// dashboard (Expected · Collected · Pending · Defaulters, per build_plan §4C).
///
/// Pure Dart. Computed from a set of challans by [FinanceSummary.fromChallans]
/// so the same aggregation is never duplicated across screens.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/constants/app_constants.dart';
import 'fee_challan.dart';

part 'finance_summary.freezed.dart';

@freezed
class FinanceSummary with _$FinanceSummary {
  const FinanceSummary._();

  const factory FinanceSummary({
    required double expected,
    required double collected,
    required double pending,
    required int defaulters,

    /// Of [pending], how much is already past its due date.
    @Default(0) double overdue,

    /// Debt rolled forward from an earlier challan and still sitting in
    /// [pending]. Reported separately because "this month's fees" and "last
    /// month's shortfall" are different conversations with a guardian.
    @Default(0) double arrears,

    /// Challans that have taken some money but are not settled.
    @Default(0) int partiallyPaid,
  }) = _FinanceSummary;

  /// Collection rate as a fraction 0..1 (0 when nothing is expected).
  double get collectionRate => expected == 0 ? 0 : collected / expected;

  /// Aggregate a list of challans into the headline KPIs.
  ///
  /// The accounting has to survive two things a naive `status == paid` sum
  /// gets wrong:
  ///
  /// * **Part payments.** Money received against an unsettled challan is
  ///   collected, not pending. Counting only fully-paid challans understates
  ///   the day's takings.
  /// * **Carried-forward debt.** When a balance rolls onto the next challan it
  ///   exists in two places — as the source's balance and as the target's
  ///   arrears. Summing both double-counts the same rupees, so carried-over
  ///   challans are excluded from [pending]: the debt is counted where it is
  ///   now owed, not where it started.
  ///
  /// [expected] is therefore derived (collected + pending) rather than summed
  /// off the challans, which keeps it equal to the real net demand.
  /// A "defaulter" is a distinct student with at least one overdue challan.
  factory FinanceSummary.fromChallans(List<FeeChallan> challans) {
    var collected = 0.0;
    var pending = 0.0;
    var overdue = 0.0;
    var arrears = 0.0;
    var partiallyPaid = 0;
    final defaulterIds = <String>{};

    for (final c in challans) {
      // Real money, wherever it landed — including on a challan whose
      // remaining balance was later rolled forward.
      collected += c.received;

      if (c.status == FeeStatus.carriedOver) continue;

      pending += c.balance;
      arrears += c.arrears;
      if (c.isPartiallyPaid) partiallyPaid++;
      if (c.isOverdue) {
        overdue += c.balance;
        defaulterIds.add(c.studentId);
      }
    }

    double round(double v) => double.parse(v.toStringAsFixed(2));

    return FinanceSummary(
      expected: round(collected + pending),
      collected: round(collected),
      pending: round(pending),
      defaulters: defaulterIds.length,
      overdue: round(overdue),
      arrears: round(arrears),
      partiallyPaid: partiallyPaid,
    );
  }
}
