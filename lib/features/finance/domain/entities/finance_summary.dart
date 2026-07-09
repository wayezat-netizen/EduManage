/// Domain value object — the aggregated finance KPIs shown on the Finance
/// dashboard (Expected · Collected · Pending · Defaulters, per build_plan §4C).
///
/// Pure Dart. Computed from a set of challans by [FinanceSummary.fromChallans]
/// so the same aggregation is never duplicated across screens.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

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
  }) = _FinanceSummary;

  /// Collection rate as a fraction 0..1 (0 when nothing is expected).
  double get collectionRate => expected == 0 ? 0 : collected / expected;

  /// Aggregate a list of challans into the four headline KPIs. A "defaulter"
  /// is a distinct student with at least one overdue (unpaid, past-due) challan.
  factory FinanceSummary.fromChallans(List<FeeChallan> challans) {
    var expected = 0.0;
    var collected = 0.0;
    var pending = 0.0;
    final defaulterIds = <String>{};

    for (final c in challans) {
      expected += c.amount;
      if (c.status == 'paid') {
        collected += c.amount;
      } else {
        pending += c.amount;
        if (c.isOverdue) defaulterIds.add(c.studentId);
      }
    }

    return FinanceSummary(
      expected: expected,
      collected: collected,
      pending: pending,
      defaulters: defaulterIds.length,
    );
  }
}
