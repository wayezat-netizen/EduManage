/// Domain entity — a teacher's assignment to teach one subject to one class,
/// optionally scoped to a curriculum track. Pure Dart. Corresponds to a row in
/// `teacher_subject_assignments`; `subjectName`/`className` are denormalized
/// read-only labels the query joins in.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'teacher_assignment.freezed.dart';

@freezed
class TeacherAssignment with _$TeacherAssignment {
  const factory TeacherAssignment({
    required String id,
    required String staffId,
    required String subjectId,
    required String subjectName,
    required String classId,
    required String className,
    String? curriculumType,
  }) = _TeacherAssignment;
}
