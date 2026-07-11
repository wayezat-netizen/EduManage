/// Repository interface (domain layer) for fee plans — serves both the Class
/// Fee Plan and Student Fee Plan screens off one abstraction (audit §B.4's
/// two-tier hierarchy is modelled via [FeePlan.scope], not two repositories).
///
/// Presentation depends on this; the Supabase impl lands in Phase 2 behind the
/// same interface (the in-memory mock is wired for Phase 1).
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/fee_plan.dart';

abstract class FeePlanRepository {
  /// All class-scoped default plans for the school.
  Future<Either<Failure, List<FeePlan>>> fetchClassPlans();

  /// All student-scoped override plans for the school.
  Future<Either<Failure, List<FeePlan>>> fetchStudentPlans();

  /// Create or update a plan (keyed by [FeePlan.id]).
  Future<Either<Failure, FeePlan>> savePlan(FeePlan plan);

  /// Remove a plan.
  Future<Either<Failure, Unit>> deletePlan(String id);
}
