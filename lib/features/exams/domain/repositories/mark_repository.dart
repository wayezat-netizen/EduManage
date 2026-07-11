/// Repository interface (domain layer) for exam marks. Teacher/Admin write
/// marks per exam+subject; Results and Report Card read all marks for an exam.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/mark.dart';

abstract class MarkRepository {
  /// The marks-entry grid for one subject of an exam — exactly one row per
  /// student in [classId], carrying the existing mark or a blank one.
  Future<Either<Failure, List<Mark>>> fetchGrid({
    required String examId,
    required String classId,
    required String subjectId,
  });

  /// Every mark recorded for an exam (all subjects) — used to compute results
  /// and report cards.
  Future<Either<Failure, List<Mark>>> fetchExamMarks(String examId);

  /// Bulk upsert the marks for one exam+subject (the marks-entry grid save).
  Future<Either<Failure, Unit>> saveMarks(List<Mark> marks);
}
