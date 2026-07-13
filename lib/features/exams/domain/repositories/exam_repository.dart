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

  /// Create a single exam directly (used by Board's "Add Board Exam" and
  /// Cambridge's "Start Cambridge Exam", which create one exam at a time rather
  /// than a whole term batch). Returns the created exam.
  Future<Either<Failure, Exam>> createExam({
    required String curriculumType,
    required String classId,
    required String className,
    required String termName,
    required String name,
    required List<ExamSubject> subjects,
    String? boardGroupId,
    String? examType,
  });

  /// The exam most relevant to a student (their own class's term exam), for the
  /// Student role's read-only Marks & Grades / Report Card. Null if none.
  Future<Either<Failure, Exam?>> examForStudent(String studentId);
}
