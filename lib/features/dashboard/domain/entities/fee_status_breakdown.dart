/// Domain value object — how this term's fee challans break down by status,
/// for the Admin dashboard's Fee Status donut. Pure Dart: no Flutter, no
/// Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'fee_status_breakdown.freezed.dart';

@freezed
class FeeStatusBreakdown with _$FeeStatusBreakdown {
  const FeeStatusBreakdown._();

  const factory FeeStatusBreakdown({
    required int paidCount,
    required int pendingCount,
    required int overdueCount,
  }) = _FeeStatusBreakdown;

  int get totalCount => paidCount + pendingCount + overdueCount;

  /// Share of challans paid (0–1) — the donut's center figure.
  double get paidPct => totalCount == 0 ? 0 : paidCount / totalCount;
}
