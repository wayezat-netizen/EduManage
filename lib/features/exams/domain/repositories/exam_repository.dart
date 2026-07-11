/// Repository interface (domain layer) for exams. One engine serves all four
/// curriculum systems — callers scope by `curriculumType`.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/exam.dart';

abstract class ExamRepository {
  /// All exams for a curriculum track (`CurriculumType` value).
  Future<Either<Failure, List<Exam>>> fetchExams(String curriculumType);

  /// "Start Term Examination" — generates one [Exam] per class in the given
  /// curriculum for [termName] (skipping classes that already have one for that
  /// term). Returns the exams created. Audit §B.3: this is the workflow gate
  /// that produces per-class exam records for a term.
  Future<Either<Failure, List<Exam>>> startTerm({
    required String curriculumType,
    required String termName,
  });

  /// The exam most relevant to a student (their own class's term exam), for the
  /// Student role's read-only Marks & Grades / Report Card. Null if none.
  Future<Either<Failure, Exam?>> examForStudent(String studentId);
}
