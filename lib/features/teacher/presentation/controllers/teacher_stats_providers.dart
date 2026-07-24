/// Aggregates "today" numbers for the Teacher dashboard's 4 stat cards —
/// present/absent (from Attendance) and classes-today (from Timetable) —
/// across every class the signed-in teacher teaches. Reuses the existing
/// Attendance/Timetable repositories; no new data source.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../attendance/presentation/controllers/attendance_providers.dart';
import '../../../teachers/presentation/controllers/current_staff_provider.dart';
import '../../../timetable/presentation/controllers/timetable_providers.dart';
import 'teacher_dashboard_controller.dart';

class TeacherTodayStats {
  final int presentToday;
  final int absentToday;
  final int classesToday;

  const TeacherTodayStats({
    required this.presentToday,
    required this.absentToday,
    required this.classesToday,
  });

  static const empty = TeacherTodayStats(
    presentToday: 0,
    absentToday: 0,
    classesToday: 0,
  );
}

final teacherTodayStatsProvider =
    FutureProvider.autoDispose<TeacherTodayStats>((ref) async {
  final staffId = ref.watch(currentStaffIdProvider);
  final sum = await ref.watch(teacherDashboardControllerProvider.future);

  if (staffId == null || sum.classes.isEmpty) return TeacherTodayStats.empty;

  final attendanceRepo = ref.watch(attendanceRepositoryProvider);
  final today = dateOnly(DateTime.now());

  var present = 0;
  var absent = 0;
  for (final c in sum.classes) {
    final res =
        await attendanceRepo.rosterForClass(classId: c.id, date: today);
    final roster = res.getOrElse((_) => []);
    for (final r in roster) {
      if (r.status == 'present') present++;
      if (r.status == 'absent') absent++;
    }
  }

  final timetableRepo = ref.watch(timetableRepositoryProvider);
  final slotsResult = await timetableRepo.slotsForTeacher(staffId);
  final slots = slotsResult.getOrElse((_) => []);
  final weekday = DateTime.now().weekday;
  final classesToday =
      slots.where((s) => s.weekday == weekday).map((s) => s.classId).toSet().length;

  return TeacherTodayStats(
    presentToday: present,
    absentToday: absent,
    classesToday: classesToday,
  );
});