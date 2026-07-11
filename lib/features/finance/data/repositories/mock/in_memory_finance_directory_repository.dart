/// Phase-1 in-memory [FinanceDirectoryRepository] — canned classes + students
/// so finance pickers/queues work without a cross-module dependency on the
/// School/Student modules (build_plan §4C). Read-only.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../domain/entities/finance_refs.dart';
import '../../../domain/repositories/finance_directory_repository.dart';
import 'mock_finance_data.dart';

class InMemoryFinanceDirectoryRepository
    implements FinanceDirectoryRepository {
  @override
  Future<Either<Failure, List<ClassRef>>> fetchClasses() async =>
      Right(seedFinanceClasses());

  @override
  Future<Either<Failure, List<StudentRef>>> fetchStudents() async =>
      Right(seedFinanceStudents());
}
