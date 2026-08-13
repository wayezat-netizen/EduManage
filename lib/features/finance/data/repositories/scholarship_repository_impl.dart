/// Supabase-backed [ScholarshipRepository]. Presentation layer is untouched —
/// it only ever depended on the domain interface.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/scholarship.dart';
import '../../domain/repositories/scholarship_repository.dart';
import '../datasources/scholarship_remote_data_source.dart';

class ScholarshipRepositoryImpl implements ScholarshipRepository {
  ScholarshipRepositoryImpl(this._ds);
  final ScholarshipRemoteDataSource _ds;

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Scholarship>>> fetchScholarships() =>
      _guard(() => _ds.fetchScholarships());

  @override
  Future<Either<Failure, Scholarship>> award(Scholarship scholarship) =>
      _guard(() => _ds.award(scholarship));

  @override
  Future<Either<Failure, Scholarship>> updateStatus(
    String id,
    String status,
  ) => _guard(() => _ds.updateStatus(id, status));
}
