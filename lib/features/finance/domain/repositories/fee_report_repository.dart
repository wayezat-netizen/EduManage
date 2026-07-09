/// Repository interface (domain layer) for finance reporting/KPIs. Backs the
/// Finance dashboard (Expected · Collected · Pending · Defaulters).
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/finance_summary.dart';

abstract class FeeReportRepository {
  /// Headline KPIs for the whole school (current academic period).
  Future<Either<Failure, FinanceSummary>> summary();
}
