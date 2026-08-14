/// A teacher-created, mark-bearing classroom assessment.
///
/// Assessments are records rather than fixed slots: a teacher can create as
/// many quizzes and assignments as their class needs.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'assessment_item.freezed.dart';

enum AssessmentKind {
  quiz('quiz', 'Quiz'),
  assignment('assignment', 'Assignment');

  const AssessmentKind(this.value, this.label);
  final String value;
  final String label;

  static AssessmentKind fromValue(String value) =>
      AssessmentKind.values.firstWhere(
        (kind) => kind.value == value,
        orElse: () => AssessmentKind.assignment,
      );
}

@freezed
class AssessmentItem with _$AssessmentItem {
  const factory AssessmentItem({
    required String id,
    required String teacherId,
    required String classId,
    required String className,
    required String subjectName,
    required String termId,
    required String termName,
    required AssessmentKind kind,
    required String title,
    String? description,
    required double maxMarks,
    DateTime? dueDate,
    required DateTime createdAt,
  }) = _AssessmentItem;
}
