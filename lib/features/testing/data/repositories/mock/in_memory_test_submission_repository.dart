/// Phase-1 in-memory [TestSubmissionRepository]. Backed by a static list so
/// data survives across widget rebuilds within the same app session (no
/// backend yet â€” Phase 2 swaps this for a Supabase Storage + Postgres impl).
library;

import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../domain/entities/test_submission.dart';
import '../../../domain/repositories/test_submission_repository.dart';

class InMemoryTestSubmissionRepository implements TestSubmissionRepository {
  static final List<TestSubmission> _store = [];
  static int _counter = 0;

  @override
  Future<Either<Failure, Unit>> submit({
    required String studentId,
    required String studentName,
    required String classId,
    required String className,
    required String subjectName,
    required String fileName,
    Uint8List? fileBytes,
  }) async {
    _counter++;
    _store.insert(
      0,
      TestSubmission(
        id: 'sub-$_counter',
        studentId: studentId,
        studentName: studentName,
        classId: classId,
        className: className,
        subjectName: subjectName,
        fileName: fileName,
        fileBytes: fileBytes,
        submittedAt: DateTime.now(),
      ),
    );
    return const Right(unit);
  }

  @override
  Future<Either<Failure, List<TestSubmission>>> fetchAll() async {
    return Right(List.unmodifiable(_store));
  }

  @override
  Future<Either<Failure, List<TestSubmission>>> fetchForStudent(
    String studentId,
  ) async {
    return Right(_store.where((s) => s.studentId == studentId).toList());
  }

  @override
  Future<Either<Failure, Unit>> grade({
    required String submissionId,
    required double marksObtained,
    required String remarks,
  }) async {
    final index = _store.indexWhere((s) => s.id == submissionId);
    if (index == -1) {
      return const Left(ValidationFailure('Submission not found.'));
    }
    _store[index] = _store[index].copyWith(
      status: 'graded',
      marksObtained: marksObtained,
      remarks: remarks,
      gradedAt: DateTime.now(),
    );
    return const Right(unit);
  }
}
