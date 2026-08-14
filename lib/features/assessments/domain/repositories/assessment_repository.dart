library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/assessment_item.dart';

abstract class AssessmentRepository {
  Future<Either<Failure, List<AssessmentItem>>> fetchForTeacher(
    String teacherId,
  );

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
