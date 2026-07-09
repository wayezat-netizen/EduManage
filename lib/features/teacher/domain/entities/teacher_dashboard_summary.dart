/// Domain value object — the KPIs + class list shown on the Teacher dashboard
/// (build_plan §4B). Pure Dart: no Flutter, no Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../attendance/domain/entities/class_info.dart';

part 'teacher_dashboard_summary.freezed.dart';

@freezed
class TeacherDashboardSummary with _$TeacherDashboardSummary {
  const TeacherDashboardSummary._();

  const factory TeacherDashboardSummary({
    required int studentsCount,
    required double todayAttendancePct,
    required int pendingMarks,
    required int pendingHomework,
    required List<ClassInfo> classes,
  }) = _TeacherDashboardSummary;

  /// Number of classes the teacher is assigned to.
  int get classesCount => classes.length;
}
