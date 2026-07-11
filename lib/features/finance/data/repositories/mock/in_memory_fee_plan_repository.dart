/// Phase-1 in-memory [FeePlanRepository] — canned data, no backend. Swapped for
/// a Supabase-backed impl in Phase 2 behind the same interface.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../domain/entities/fee_plan.dart';
import '../../../domain/repositories/fee_plan_repository.dart';
import 'mock_finance_data.dart';

class InMemoryFeePlanRepository implements FeePlanRepository {
  InMemoryFeePlanRepository()
      : _classPlans = seedClassPlans().toList(),
        _studentPlans = seedStudentPlans().toList();

  final List<FeePlan> _classPlans;
  final List<FeePlan> _studentPlans;
  var _seq = 100;

  List<FeePlan> _listFor(PlanScope scope) =>
      scope == PlanScope.classPlan ? _classPlans : _studentPlans;

  @override
  Future<Either<Failure, List<FeePlan>>> fetchClassPlans() async =>
      Right(List.unmodifiable(_classPlans));

  @override
  Future<Either<Failure, List<FeePlan>>> fetchStudentPlans() async =>
      Right(List.unmodifiable(_studentPlans));

  @override
  Future<Either<Failure, FeePlan>> savePlan(FeePlan plan) async {
    final list = _listFor(plan.scope);
    final i = list.indexWhere((p) => p.id == plan.id);
    if (i == -1) {
      // New plan — assign an id if the caller left it blank.
      final saved =
          plan.id.isEmpty ? plan.copyWith(id: 'fp-${++_seq}') : plan;
      list.add(saved);
      return Right(saved);
    }
    list[i] = plan;
    return Right(plan);
  }

  @override
  Future<Either<Failure, Unit>> deletePlan(String id) async {
    _classPlans.removeWhere((p) => p.id == id);
    _studentPlans.removeWhere((p) => p.id == id);
    return const Right(unit);
  }
}
