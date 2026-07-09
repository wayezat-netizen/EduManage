/// DTO for a `teacher_subject_assignments` row + its mapper.
///
/// `subject_name` / `class_name` are read-only denormalized labels the query
/// selects via embedded joins on `subjects` / `class_sections`; they are never
/// written back.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/teacher_assignment.dart';

part 'teacher_assignment_dto.freezed.dart';
part 'teacher_assignment_dto.g.dart';

@freezed
class TeacherAssignmentDto with _$TeacherAssignmentDto {
  const TeacherAssignmentDto._();

  const factory TeacherAssignmentDto({
    required String id,
    @JsonKey(name: 'staff_id') required String staffId,
    @JsonKey(name: 'subject_id') required String subjectId,
    @JsonKey(name: 'class_id') required String classId,
    @JsonKey(name: 'subject_name') String? subjectName,
    @JsonKey(name: 'class_name') String? className,
    @JsonKey(name: 'curriculum_type') String? curriculumType,
  }) = _TeacherAssignmentDto;

  factory TeacherAssignmentDto.fromJson(Map<String, dynamic> json) =>
      _$TeacherAssignmentDtoFromJson(json);

  TeacherAssignment toEntity() => TeacherAssignment(
        id: id,
        staffId: staffId,
        subjectId: subjectId,
        subjectName: subjectName ?? '—',
        classId: classId,
        className: className ?? '—',
        curriculumType: curriculumType,
      );
}
