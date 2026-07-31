/// Domain value object — the KPIs + at-a-glance panels shown on the Admin
/// dashboard. Pure Dart: no Flutter, no Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

import 'activity_log_entry.dart';
import 'fee_status_breakdown.dart';
import 'monthly_fee_point.dart';
import 'schedule_item.dart';

part 'admin_dashboard_summary.freezed.dart';

@freezed
class AdminDashboardSummary with _$AdminDashboardSummary {
  const factory AdminDashboardSummary({
    required int totalStudents,
    required int totalStaff,
    required double attendanceTodayPct,
    required double feesCollected,
    required List<MonthlyFeePoint> feeCollectionSeries,
    required FeeStatusBreakdown feeStatusBreakdown,
    required List<ActivityLogEntry> recentActivity,
    required List<ScheduleItem> todaysSchedule,
    // Optional period-over-period deltas driving each KPI tile's badge.
    double? studentsDeltaPct,
    int? staffDelta,
    double? feesDeltaPct,
    double? attendanceDeltaPct,
  }) = _AdminDashboardSummary;
}