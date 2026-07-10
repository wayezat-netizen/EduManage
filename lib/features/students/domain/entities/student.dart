import 'package:freezed_annotation/freezed_annotation.dart';

part 'student.freezed.dart';

@freezed
class Student with _$Student {
  const factory Student({
    required String id,
    required String fullName,
    String? rollNumber,
    String? classId,
    String? className,
    String? sectionId,
    String? sectionName,
    String? gender,
    DateTime? dateOfBirth,
    required String status,
    String? guardianName,
    String? guardianPhone,
  }) = _Student;
}
