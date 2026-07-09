/// Domain entity — one student's attendance mark for a given day. Used as the
/// editable row model on the Mark Attendance screen and persisted to the
/// `attendance` table. `status` is one of [AttendanceStatus.present] /
/// [AttendanceStatus.absent] / [AttendanceStatus.leave].
///
/// Pure Dart: no Flutter, no Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'student_attendance.freezed.dart';

@freezed
class StudentAttendance with _$StudentAttendance {
  const factory StudentAttendance({
    required String studentId,
    required String studentName,
    required String rollNo,
    required String status,
  }) = _StudentAttendance;
}
