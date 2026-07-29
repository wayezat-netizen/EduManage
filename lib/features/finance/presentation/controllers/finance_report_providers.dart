/// Read-only providers for the report screens. Complete Fee Reports switches
/// between the per-class and per-student breakdowns; Yearly Reports reads the
/// per-academic-year rows. All derive from [feeReportRepositoryProvider], so
/// they recompute when the underlying challans change (e.g. a mark-paid).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/finance_report.dart';
import '../../domain/entities/finance_summary.dart';
import 'challan_controller.dart';
import 'finance_providers.dart';

/// School-wide grand-total for the "Complete Finance Report" variant (audit
/// §B.4): the aggregate KPIs plus installment-challan counts (total / paid /
/// remaining), derived from the live challan list so it tracks mark-paid.
class CompleteFinanceReport {
  const CompleteFinanceReport({
    required this.summary,
    required this.totalChallans,
    required this.paidChallans,
    this.partialChallans = 0,
    this.carriedForwardChallans = 0,
  });

  final FinanceSummary summary;
  final int totalChallans;
  final int paidChallans;

  /// Took some money, still owes the rest.
  final int partialChallans;

  /// Closed because the balance moved onto a later challan.
  final int carriedForwardChallans;

  int get remainingChallans => totalChallans - paidChallans;
}

final completeFinanceReportProvider = FutureProvider<CompleteFinanceReport>((
  ref,
) async {
  final challans = await ref.watch(challanControllerProvider.future);
  // Carried-forward challans are closed, not live demands — counting them in
  // the total would inflate "remaining" with debt that is already restated on
  // a later challan.
  final live = challans
      .where((c) => c.status != FeeStatus.carriedOver)
      .toList();
  return CompleteFinanceReport(
    summary: FinanceSummary.fromChallans(challans),
    totalChallans: live.length,
    // Settled counts whether it was cleared in one go or over several
    // receipts — the old `status == paid` test missed the latter.
    paidChallans: live.where((c) => c.isSettled).length,
    partialChallans: live.where((c) => c.isPartiallyPaid).length,
    carriedForwardChallans: challans.length - live.length,
  );
});

final feeByClassProvider = FutureProvider<List<NamedSummary>>((ref) async {
  ref.watch(challanRepositoryProvider); // recompute after challan mutations
  final result = await ref.watch(feeReportRepositoryProvider).byClass();
  return result.getOrElse((failure) => throw failure);
});

final feeByStudentProvider = FutureProvider<List<NamedSummary>>((ref) async {
  ref.watch(challanRepositoryProvider);
  final result = await ref.watch(feeReportRepositoryProvider).byStudent();
  return result.getOrElse((failure) => throw failure);
});

final yearlyReportProvider = FutureProvider<List<YearlySummary>>((ref) async {
  final result = await ref.watch(feeReportRepositoryProvider).yearly();
  return result.getOrElse((failure) => throw failure);
});
