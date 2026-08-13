/// Supabase-backed [FeePlanRepository]. Presentation layer is untouched — it
/// only ever depended on the domain interface.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/fee_plan.dart';
import '../../domain/repositories/fee_plan_repository.dart';
import '../datasources/fee_plan_remote_data_source.dart';

class FeePlanRepositoryImpl implements FeePlanRepository {
  FeePlanRepositoryImpl(this._ds);
  final FeePlanRemoteDataSource _ds;

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<FeePlan>>> fetchClassPlans() =>
      _guard(() => _ds.fetchClassPlans());

  @override
  Future<Either<Failure, List<FeePlan>>> fetchStudentPlans() =>
      _guard(() => _ds.fetchStudentPlans());

  @override
  Future<Either<Failure, FeePlan>> savePlan(FeePlan plan) => _guard(() {
    return plan.id.isEmpty ? _ds.insertPlan(plan) : _ds.updatePlan(plan);
  });

  @override
  Future<Either<Failure, Unit>> deletePlan(String id) =>
      _guard(() => _ds.deletePlan(id).then((_) => unit));
}
