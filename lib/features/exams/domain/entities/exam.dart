/// Domain entities for the Examination module — one shared exam engine behind
/// the four separate curriculum systems (audit Part A.4: Junior / Middle /
/// Board / Cambridge). An [Exam] is a term examination for ONE class in ONE
/// curriculum, carrying the subjects (each with its own max marks) that will be
/// graded. `curriculumType` is the discriminator (one of `CurriculumType`).
///
/// Pure Dart: no Flutter, no Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'exam.freezed.dart';

@freezed
class ExamSubject with _$ExamSubject {
  const factory ExamSubject({
    required String subjectId,
    required String subjectName,
    required double maxMarks,
  }) = _ExamSubject;
}

@freezed
class Exam with _$Exam {
  const factory Exam({
    required String id,
    required String schoolId,
    required String curriculumType,
    required String classId,
    required String className,
    required String termName,
    required String name,
    required List<ExamSubject> subjects,

    /// Locked exams are read-only (audit: classes/exams can be "Locked").
    @Default(false) bool locked,

    /// When this exam sits in the calendar. The monthly performance report
    /// groups by it; the term report does not need it, because [termName]
    /// already places the exam. Null on rows created before it existed, which
    /// simply keeps them out of the monthly view.
    DateTime? heldOn,

    /// Board only — the [BoardGroup] this exam is tied to (audit §B.3).
    String? boardGroupId,

    /// Board / Cambridge only — the exam-type vocabulary that differs per
    /// curriculum (Assessment/Grand/Send Up… for Board; Quiz/Week/Mock/Final
    /// Term Result/Monthly for Cambridge). Null for Junior/Middle term exams.
    String? examType,
  }) = _Exam;
}
