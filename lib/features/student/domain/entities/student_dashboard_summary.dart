/// Domain value object — the KPIs shown on the Student dashboard (build_plan
/// §4A). Pure Dart: no Flutter, no Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'student_dashboard_summary.freezed.dart';

@freezed
class StudentDashboardSummary with _$StudentDashboardSummary {
  const StudentDashboardSummary._();

  const factory StudentDashboardSummary({
    required double attendancePct,
    required double feesDue,
    required int unreadNotices,
    required int classesToday,
    String? nextClass,
  }) = _StudentDashboardSummary;

  bool get hasDues => feesDue > 0;
}
