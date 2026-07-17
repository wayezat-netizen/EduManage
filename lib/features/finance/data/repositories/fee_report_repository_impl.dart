/// [FeeReportRepository] that aggregates challans into the dashboard KPIs and
/// the report breakdowns via [FinanceSummary.fromChallans], so the aggregation
/// rule lives in exactly one place (the domain).
///
/// This impl is Phase-agnostic: it composes over whichever [ChallanRepository]
/// is wired (the in-memory mock in Phase 1, Supabase in Phase 2). Only [yearly]
/// is canned mock data — real per-academic-year rollups need the
/// `academic_years` table, which doesn't exist yet.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/fee_challan.dart';
import '../../domain/entities/finance_report.dart';
import '../../domain/entities/finance_summary.dart';
import '../../domain/repositories/challan_repository.dart';
import '../../domain/repositories/fee_report_repository.dart';
import 'mock/mock_finance_data.dart';

class FeeReportRepositoryImpl implements FeeReportRepository {
  FeeReportRepositoryImpl(this._challans);

  final ChallanRepository _challans;

  @override
  Future<Either<Failure, FinanceSummary>> summary() async {
    final result = await _challans.fetchChallans();
    return result.map(FinanceSummary.fromChallans);
  }

  @override
  Future<Either<Failure, List<NamedSummary>>> byClass() async {
    final result = await _challans.fetchChallans();
    return result.map(
      (challans) =>
          _group(challans, (c) => c.className).entries
              .map(
                (e) => NamedSummary(
                  label: e.key,
                  sublabel: '${e.value.length} challan(s)',
                  summary: FinanceSummary.fromChallans(e.value),
                ),
              )
              .toList()
            ..sort((a, b) => a.label.compareTo(b.label)),
    );
  }

  @override
  Future<Either<Failure, List<NamedSummary>>> byStudent() async {
    final result = await _challans.fetchChallans();
    return result.map(
      (challans) =>
          _group(challans, (c) => c.studentId).values
              .map(
                (rows) => NamedSummary(
                  label: rows.first.studentName,
                  sublabel: rows.first.className,
                  summary: FinanceSummary.fromChallans(rows),
                ),
              )
              .toList()
            ..sort((a, b) => a.label.compareTo(b.label)),
    );
  }

  @override
  Future<Either<Failure, List<YearlySummary>>> yearly() async =>
      Right(seedYearlySummaries());

  /// Buckets challans by a string key, preserving insertion order.
  Map<String, List<FeeChallan>> _group(
    List<FeeChallan> challans,
    String Function(FeeChallan) key,
  ) {
    final map = <String, List<FeeChallan>>{};
    for (final c in challans) {
      map.putIfAbsent(key(c), () => []).add(c);
    }
    return map;
  }
}
