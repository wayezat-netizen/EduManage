/// Computed view models for exam results / report cards, plus the grading
/// scale. Derived from an [Exam]'s subjects + a student's [Mark]s so the
/// aggregation lives in exactly one place.
///
/// Grade scale: A+ ≥90, A ≥80, B+ ≥70, B ≥60, C ≥50, D ≥40, R <40 (pass mark
/// 40%). `R` is "reappear" rather than `F`.
///
/// NOTE: this comment previously described a different scale (A+ ≥80, A ≥70,
/// B ≥60 … F) than the code below implements. The code is the source of truth —
/// corroborated by `GradeCell` in the Examination UI, which independently
/// documents and tones the same seven grades (A+, A, B+, B, C, D, R).
/// The audit (Part D) leaves the reference site's exact formula unconfirmed, so
/// this is a sensible standard used consistently across the module.
///
/// Pure Dart: no Flutter, no Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'exam_result.freezed.dart';

/// Pass mark as a percentage.
const double kPassPercentage = 40;

/// Letter grade for a 0–100 percentage.
String gradeFor(double percentage) {
  if (percentage >= 90) return 'A+';
  if (percentage >= 80) return 'A';
  if (percentage >= 70) return 'B+';
  if (percentage >= 60) return 'B';
  if (percentage >= 50) return 'C';
  if (percentage >= 40) return 'D';
  return 'R';
}

@freezed
class SubjectScore with _$SubjectScore {
const SubjectScore._();

const factory SubjectScore({
  required String subjectName,
  required double maxMarks,

  /// Null until the mark is entered.
  double? obtained,
}) = _SubjectScore;

bool get isEntered => obtained != null;
bool get passed => (obtained ?? 0) >= maxMarks * (kPassPercentage / 100);
}

@freezed
class StudentExamResult with _$StudentExamResult {
const StudentExamResult._();

const factory StudentExamResult({
  required String studentId,
  required String studentName,
  required List<SubjectScore> scores,
}) = _StudentExamResult;

double get obtainedTotal =>
    scores.fold(0, (sum, s) => sum + (s.obtained ?? 0));

double get maxTotal => scores.fold(0, (sum, s) => sum + s.maxMarks);

double get percentage => maxTotal == 0 ? 0 : (obtainedTotal / maxTotal) * 100;

String get grade => gradeFor(percentage);

/// Passed overall = at/above the aggregate pass mark AND no failed subject.
bool get passed =>
    percentage >= kPassPercentage && scores.every((s) => s.passed);
}
