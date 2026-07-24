/// Repository interface (domain layer) for test submissions. Presentation
/// depends only on this abstraction, never on storage/Supabase directly.
library;

import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/test_submission.dart';

abstract class TestSubmissionRepository {
  Future<Either<Failure, Unit>> submit({
    required String studentId,
    required String studentName,
    required String classId,
    required String className,
    required String subjectName,
    required String fileName,
    Uint8List? fileBytes,
  });

  Future<Either<Failure, List<TestSubmission>>> fetchAll();

  Future<Either<Failure, List<TestSubmission>>> fetchForStudent(
    String studentId,
  );

  Future<Either<Failure, Unit>> grade({
    required String submissionId,
    required double marksObtained,
    required String remarks,
  });
}
