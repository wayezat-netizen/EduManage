/// Hand-written JSON mappers for the Examination entities.
///
/// Same DTO-mapper convention as `finance_json.dart` / `student_json.dart`:
/// no codegen, and the persisted shape is reviewable in one place.
library;

import '../../domain/entities/exam.dart';
import '../../domain/entities/mark.dart';

// ── Exam ───────────────────────────────────────────────────────────────────

Map<String, dynamic> examSubjectToJson(ExamSubject s) => {
  'subjectId': s.subjectId,
  'subjectName': s.subjectName,
  'maxMarks': s.maxMarks,
};

ExamSubject examSubjectFromJson(Map<String, dynamic> json) => ExamSubject(
  subjectId: json['subjectId'] as String,
  subjectName: json['subjectName'] as String,
  maxMarks: (json['maxMarks'] as num).toDouble(),
);

Map<String, dynamic> examToJson(Exam e) => {
  'id': e.id,
  'schoolId': e.schoolId,
  'curriculumType': e.curriculumType,
  'classId': e.classId,
  'className': e.className,
  'termName': e.termName,
  'name': e.name,
  'subjects': [for (final s in e.subjects) examSubjectToJson(s)],
  'locked': e.locked,
  if (e.heldOn != null) 'heldOn': e.heldOn!.toIso8601String(),
  if (e.boardGroupId != null) 'boardGroupId': e.boardGroupId,
  if (e.examType != null) 'examType': e.examType,
};

Exam examFromJson(Map<String, dynamic> json) => Exam(
  id: json['id'] as String,
  schoolId: json['schoolId'] as String,
  curriculumType: json['curriculumType'] as String,
  classId: json['classId'] as String,
  className: json['className'] as String,
  termName: json['termName'] as String,
  name: json['name'] as String,
  subjects: [
    for (final s in (json['subjects'] as List? ?? const []))
      examSubjectFromJson(Map<String, dynamic>.from(s as Map)),
  ],
  locked: json['locked'] as bool? ?? false,
  heldOn: json['heldOn'] == null
      ? null
      : DateTime.tryParse(json['heldOn'] as String),
  boardGroupId: json['boardGroupId'] as String?,
  examType: json['examType'] as String?,
);

// ── Mark ───────────────────────────────────────────────────────────────────

Map<String, dynamic> markToJson(Mark m) => {
  'examId': m.examId,
  'studentId': m.studentId,
  'studentName': m.studentName,
  'subjectId': m.subjectId,
  if (m.marksObtained != null) 'marksObtained': m.marksObtained,
};

Mark markFromJson(Map<String, dynamic> json) => Mark(
  examId: json['examId'] as String,
  studentId: json['studentId'] as String,
  studentName: json['studentName'] as String,
  subjectId: json['subjectId'] as String,
  marksObtained: (json['marksObtained'] as num?)?.toDouble(),
);
