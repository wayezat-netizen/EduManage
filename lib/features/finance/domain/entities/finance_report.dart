/// Read-only view models for the Finance report screens.
///
/// [NamedSummary] wraps a [FinanceSummary] with a label so the same aggregation
/// (reused via [FinanceSummary.fromChallans]) can be presented per-class or
/// per-student. [YearlySummary] is the single-row-per-academic-year shape the
/// audit's "Yearly Reports" screen shows (Total Expected / Income Till Now /
/// Remaining).
///
/// Pure Dart, freezed for value equality.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

import 'finance_summary.dart';

part 'finance_report.freezed.dart';

@freezed
class NamedSummary with _$NamedSummary {
  const factory NamedSummary({
    required String label,
    String? sublabel,
    required FinanceSummary summary,
  }) = _NamedSummary;
}

@freezed
class YearlySummary with _$YearlySummary {
  const YearlySummary._();

  const factory YearlySummary({
    required String year,
    required double expected,
    required double collected,
  }) = _YearlySummary;

  /// Expected income not yet collected.
  double get remaining => expected - collected;

  double get collectionRate => expected == 0 ? 0 : collected / expected;
}
