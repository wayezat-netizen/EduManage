/// Domain value object — one point on the Admin dashboard's fee-collection
/// trend chart. Pure Dart: no Flutter, no Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'monthly_fee_point.freezed.dart';

@freezed
class MonthlyFeePoint with _$MonthlyFeePoint {
  const factory MonthlyFeePoint({
    required String label,
    required double collectedAmount,
    required double billedAmount,
  }) = _MonthlyFeePoint;
}
