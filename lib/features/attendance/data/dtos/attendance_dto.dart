/// Data Transfer Object for an `attendance` row + its mapper. The DTO knows
/// JSON; the domain [StudentAttendance] does not.
///
/// `student_name` / `roll_no` are read-only denormalized fields the roster
/// query selects via a join on `students`; they are never written back.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/student_attendance.dart';

part 'attendance_dto.freezed.dart';
part 'attendance_dto.g.dart';

@freezed
class AttendanceDto with _$AttendanceDto {
  const AttendanceDto._();

  const factory AttendanceDto({
    required String id,
    @JsonKey(name: 'school_id') required String schoolId,
    @JsonKey(name: 'student_id') required String studentId,
    @JsonKey(name: 'class_id') required String classId,
    required String date,
    required String status,
    @JsonKey(name: 'student_name') String? studentName,
    @JsonKey(name: 'roll_no') String? rollNo,
  }) = _AttendanceDto;

  factory AttendanceDto.fromJson(Map<String, dynamic> json) =>
      _$AttendanceDtoFromJson(json);

  StudentAttendance toEntity() => StudentAttendance(
        studentId: studentId,
        studentName: studentName ?? '—',
        rollNo: rollNo ?? '',
        status: status,
      );
}
