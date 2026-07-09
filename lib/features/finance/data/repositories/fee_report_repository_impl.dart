/// Concrete [FeeReportRepository] backed by Supabase. Aggregates challans into
/// the dashboard KPIs via [FinanceSummary.fromChallans] so the aggregation
/// rule lives in exactly one place (the domain).
///
/// NOTE: Phase-2 implementation. Phase 1 wires [MockFeeReportRepository].
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/finance_summary.dart';
import '../../domain/repositories/challan_repository.dart';
import '../../domain/repositories/fee_report_repository.dart';

class FeeReportRepositoryImpl implements FeeReportRepository {
  FeeReportRepositoryImpl(this._challans);

  final ChallanRepository _challans;

  @override
  Future<Either<Failure, FinanceSummary>> summary() async {
    final result = await _challans.fetchChallans();
    return result.map(FinanceSummary.fromChallans);
  }
}
