/// Phase-1 in-memory [FeePlanRepository] — canned data, no backend. Swapped for
/// a Supabase-backed impl in Phase 2 behind the same interface.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/id_sequence.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../domain/entities/fee_plan.dart';
import '../../../domain/repositories/fee_plan_repository.dart';
import '../../persistence/finance_json.dart';
import 'mock_finance_data.dart';

class InMemoryFeePlanRepository implements FeePlanRepository {
  InMemoryFeePlanRepository()
    : _store = JsonBoxStore<FeePlan>(
        HiveBoxes.feePlans,
        encode: feePlanToJson,
        decode: feePlanFromJson,
        idOf: (p) => p.id,
      ) {
    if (_store.isEmpty) {
      _classPlans = seedClassPlans().toList();
      _studentPlans = seedStudentPlans().toList();
      _store
        ..putAll(_classPlans)
        ..putAll(_studentPlans);
    } else {
      final all = _store.readAll();
      _classPlans = all.where((p) => p.scope == PlanScope.classPlan).toList();
      _studentPlans = all
          .where((p) => p.scope == PlanScope.studentPlan)
          .toList();
    }
    // Resume past the ids already on disk — see [highestSequence].
    _seq = highestSequence(
      [..._classPlans, ..._studentPlans].map((p) => p.id),
      'fp-',
      floor: 100,
    );
  }

  final JsonBoxStore<FeePlan> _store;
  late final List<FeePlan> _classPlans;
  late final List<FeePlan> _studentPlans;
  late int _seq;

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
      final saved = plan.id.isEmpty ? plan.copyWith(id: 'fp-${++_seq}') : plan;
      list.add(saved);
      await _store.put(saved);
      return Right(saved);
    }
    list[i] = plan;
    await _store.put(plan);
    return Right(plan);
  }

  @override
  Future<Either<Failure, Unit>> deletePlan(String id) async {
    _classPlans.removeWhere((p) => p.id == id);
    _studentPlans.removeWhere((p) => p.id == id);
    await _store.delete(id);
    return const Right(unit);
  }
}
