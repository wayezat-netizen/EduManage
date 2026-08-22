import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import 'attendance_providers.dart';

class ClassPresentToday {
  const ClassPresentToday({required this.classId, required this.className, required this.present, required this.total});
  final String classId;
  final String className;
  final int present;
  final int total;
}

/// How many students are present today, per class. Reads the SAME attendance
/// repository the teacher saves into, so it updates live.
///
/// The classes come from [teacherClassesProvider] — the same resolution the
/// Mark Attendance picker uses, which returns the whole school for an admin and
/// only their own sections for a teacher. It used to walk the offline
/// `seedClasses` list, so the summary named classes the school does not have and
/// silently omitted the ones it does.
final presentTodayByClassProvider = FutureProvider.autoDispose<List<ClassPresentToday>>((ref) async {
  final repo = ref.watch(attendanceRepositoryProvider);
  final classes = await ref.watch(teacherClassesProvider.future);
  final today = dateOnly(DateTime.now());
  final rows = <ClassPresentToday>[];
  for (final c in classes) {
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

/// How far back a student's attendance list reaches.
enum AttendanceRange {
  week('This week', 7),
  month('This month', 30),
  term1('Term 1', 90),
  term2('Term 2', 90);

  const AttendanceRange(this.label, this.days);
  final String label;
  final int days;
}

/// Student: their own status for each day in the chosen [AttendanceRange],
/// most recent last. Weekends are skipped for the month view — a 30-day list
/// padded with eight blank Saturdays and Sundays reads as missing data rather
/// than as the days off they are.
final studentAttendanceProvider = FutureProvider.autoDispose
    .family<
      List<DayAttendance>,
      ({String studentId, String classId, AttendanceRange range})
    >((ref, args) async {
      final repo = ref.watch(attendanceRepositoryProvider);
      final today = dateOnly(DateTime.now());
      final days = <DayAttendance>[];
      for (var i = args.range.days - 1; i >= 0; i--) {
        final day = today.subtract(Duration(days: i));
        if (args.range == AttendanceRange.month &&
            (day.weekday == DateTime.saturday ||
                day.weekday == DateTime.sunday)) {
          continue;
        }
        final res = await repo.rosterForClass(classId: args.classId, date: day);
        final roster = res.getOrElse((_) => []);
        final mine = roster.where((s) => s.studentId == args.studentId);
        days.add(
          DayAttendance(
            date: day,
            status: mine.isEmpty ? '—' : mine.first.status,
          ),
        );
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