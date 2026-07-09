/// Domain value object — the KPIs + at-a-glance panels shown on the Admin
/// dashboard. The admin oversees every module the reference-site control panel
/// exposes (Students, Staff, Attendance, Finance, Examination, Notices), so the
/// headline figures summarise across all of them. Pure Dart: no Flutter, no
/// Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../notices/domain/entities/notice.dart';

part 'admin_dashboard_summary.freezed.dart';

@freezed
class AdminDashboardSummary with _$AdminDashboardSummary {
  const AdminDashboardSummary._();

  const factory AdminDashboardSummary({
    required int totalStudents,
    required int totalStaff,
    required int totalTeachers,
    required double attendanceTodayPct,
    required double feesCollected,
    required double feesOutstanding,
    required int overdueChallans,
    required int pendingAdmissions,
    required int activeNotices,
    required List<Notice> recentNotices,
  }) = _AdminDashboardSummary;

  /// Share of billed fees actually collected (0–1) — drives the collection bar.
  double get collectionRate {
    final total = feesCollected + feesOutstanding;
    return total == 0 ? 0 : feesCollected / total;
  }
}
