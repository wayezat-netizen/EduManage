import 'dart:typed_data';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/homework_item.dart';
import '../entities/homework_submission.dart';

abstract class HomeworkRepository {
  Future<Either<Failure, List<HomeworkItem>>> fetchForClass(String classId);

  Future<Either<Failure, List<HomeworkItem>>> fetchAllAssignedByTeacher(String teacherId);

  Future<Either<Failure, HomeworkItem>> assign({
    required String teacherId,
    required String classId,
    required String className,
    required String subjectName,
    required String title,
    required String description,
    required DateTime dueDate,
    String? attachmentName,
    Uint8List? attachmentBytes,
  });

  Future<Either<Failure, List<HomeworkSubmission>>> submissionsFor(String homeworkId);

  Future<Either<Failure, HomeworkSubmission>> submit({
    required String homeworkId,
    required String studentId,
    required String studentName,
    required String fileName,
    required DateTime dueDate,
  });

  Future<Either<Failure, bool>> hasSubmitted(String homeworkId, String studentId);
}
