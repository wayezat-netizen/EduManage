/// Repository interface (domain layer) for finance reporting/KPIs. Backs the
/// Finance dashboard (Expected · Collected · Pending · Defaulters) and the
/// Complete Fee Reports / Yearly Reports screens.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/finance_report.dart';
import '../entities/finance_summary.dart';

abstract class FeeReportRepository {
  /// Headline KPIs for the whole school (current academic period).
  Future<Either<Failure, FinanceSummary>> summary();

  /// Per-class breakdown of the same KPIs (Complete Fee Reports, by class).
  Future<Either<Failure, List<NamedSummary>>> byClass();

  /// Per-student breakdown (Complete Fee Reports, by student).
  Future<Either<Failure, List<NamedSummary>>> byStudent();

  /// One summary row per academic year (Yearly Reports).
  Future<Either<Failure, List<YearlySummary>>> yearly();
}
