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
  });

  final FinanceSummary summary;
  final int totalChallans;
  final int paidChallans;

  int get remainingChallans => totalChallans - paidChallans;
}

final completeFinanceReportProvider = FutureProvider<CompleteFinanceReport>((
  ref,
) async {
  final challans = await ref.watch(challanControllerProvider.future);
  final paid = challans.where((c) => c.status == FeeStatus.paid).length;
  return CompleteFinanceReport(
    summary: FinanceSummary.fromChallans(challans),
    totalChallans: challans.length,
    paidChallans: paid,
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
