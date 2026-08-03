/// DTO for a `teacher_subject_assignments` row + its mapper.
///
/// `subject_name` / `class_name` are denormalized label COLUMNS on the row
/// itself — the live table has no FK to `subjects` / `sections`, so there is
/// nothing to embed-join and the labels are written alongside the ids.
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
    int? weekday,
    String? period,
    String? room,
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
    weekday: weekday,
    period: period,
    room: room,
  );
}
