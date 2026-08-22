library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/assessment_item.dart';

abstract class AssessmentRepository {
  Future<Either<Failure, List<AssessmentItem>>> fetchForTeacher(
    String teacherId,
  );

  /// Everything set for one class, whoever set it — what a **student** in that
  /// class is due to sit, and what the class's other teachers can see is
  /// already scheduled.
  ///
  /// Without this the module was write-only: a quiz or assignment could be
  /// created on the teacher's screen and then read back by nobody but its
  /// author, because [fetchForTeacher] was the only query on offer.
  Future<Either<Failure, List<AssessmentItem>>> fetchForClass(String classId);

  Future<Either<Failure, AssessmentItem>> create({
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
  });

  Future<Either<Failure, Unit>> delete(String id);
}
