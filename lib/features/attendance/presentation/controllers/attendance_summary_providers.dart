import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../data/repositories/mock/mock_attendance_data.dart';
import 'attendance_providers.dart';

class ClassPresentToday {
  const ClassPresentToday({required this.classId, required this.className, required this.present, required this.total});
  final String classId;
  final String className;
  final int present;
  final int total;
}

/// Admin: how many students are present today, per class. Reads the SAME
/// attendance repository the teacher saves into, so it updates live.
final presentTodayByClassProvider = FutureProvider.autoDispose<List<ClassPresentToday>>((ref) async {
  final repo = ref.watch(attendanceRepositoryProvider);
  final today = dateOnly(DateTime.now());
  final rows = <ClassPresentToday>[];
  for (final c in seedClasses) {
    final res = await repo.rosterForClass(classId: c.id, date: today);
    final roster = res.getOrElse((_) => []);
    final present = roster.where((s) => s.status == AttendanceStatus.present).length;
    rows.add(ClassPresentToday(classId: c.id, className: c.name, present: present, total: roster.length));
  }
  return rows;
});

class DayAttendance {
  const DayAttendance({required this.date, required this.status});
  final DateTime date;
  final String status;
}

/// Student: their own status for each of the last 7 days.
final studentWeeklyAttendanceProvider = FutureProvider.autoDispose
    .family<List<DayAttendance>, ({String studentId, String classId})>((ref, args) async {
  final repo = ref.watch(attendanceRepositoryProvider);
  final today = dateOnly(DateTime.now());
  final days = <DayAttendance>[];
  for (var i = 6; i >= 0; i--) {
    final day = today.subtract(Duration(days: i));
    final res = await repo.rosterForClass(classId: args.classId, date: day);
    final roster = res.getOrElse((_) => []);
    final mine = roster.where((s) => s.studentId == args.studentId);
    days.add(DayAttendance(date: day, status: mine.isEmpty ? '—' : mine.first.status));
  }
  return days;
});

const kMinAttendancePercentForExam = 75.0;

class AttendanceEligibility {
  const AttendanceEligibility({required this.percentage, required this.presentDays, required this.totalDays});
  final double percentage;
  final int presentDays;
  final int totalDays;
  bool get isEligible => percentage >= kMinAttendancePercentForExam;
}

/// 75% minimum-attendance exam-hall eligibility (last 30 school days).
final studentAttendanceEligibilityProvider = FutureProvider.autoDispose
    .family<AttendanceEligibility, ({String studentId, String classId})>((ref, args) async {
  final repo = ref.watch(attendanceRepositoryProvider);
  final today = dateOnly(DateTime.now());
  var present = 0;
  var total = 0;
  for (var i = 0; i < 30; i++) {
    final day = today.subtract(Duration(days: i));
    if (day.weekday == DateTime.saturday || day.weekday == DateTime.sunday) continue;
    final res = await repo.rosterForClass(classId: args.classId, date: day);
    final roster = res.getOrElse((_) => []);
    final mine = roster.where((s) => s.studentId == args.studentId);
    if (mine.isEmpty) continue;
    total++;
    if (mine.first.status == AttendanceStatus.present || mine.first.status == AttendanceStatus.late) present++;
  }
  final pct = total == 0 ? 100.0 : (present / total * 100);
  return AttendanceEligibility(percentage: pct, presentDays: present, totalDays: total);
});