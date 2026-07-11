/// Repository interface (domain layer) for scholarships. Backs both the
/// Scholarship award screen and the "Scholarships Given" approval queue.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/scholarship.dart';

abstract class ScholarshipRepository {
  /// All scholarships for the school (award + approval screens both read this).
  Future<Either<Failure, List<Scholarship>>> fetchScholarships();

  /// Award a new scholarship (created as [ScholarshipStatus.pending]).
  Future<Either<Failure, Scholarship>> award(Scholarship scholarship);

  /// Approve/reject an existing award — the confirmed state-changing action
  /// (audit Part-E decision 3: never a bare unconfirmed link).
  Future<Either<Failure, Scholarship>> updateStatus(String id, String status);
}
