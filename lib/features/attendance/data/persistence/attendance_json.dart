/// Hand-written JSON mappers for the attendance entities.
///
/// Follows the same DTO-mapper convention as `finance_json.dart` and
/// `student_json.dart` — no codegen dependency, so the entity stays a plain
/// freezed class and the persisted shape is reviewable in one place.
library;

import '../../domain/entities/student_attendance.dart';

Map<String, dynamic> studentAttendanceToJson(StudentAttendance a) => {
  'studentId': a.studentId,
  'studentName': a.studentName,
  'rollNo': a.rollNo,
  'status': a.status,
  if (a.remarks != null) 'remarks': a.remarks,
};

StudentAttendance studentAttendanceFromJson(Map<String, dynamic> json) =>
    StudentAttendance(
      studentId: json['studentId'] as String,
      studentName: json['studentName'] as String,
      rollNo: json['rollNo'] as String,
      status: json['status'] as String,
      remarks: json['remarks'] as String?,
    );
