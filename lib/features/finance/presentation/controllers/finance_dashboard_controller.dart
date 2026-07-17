/// Controller for the Finance dashboard KPIs. Loads a [FinanceSummary] via the
/// [FeeReportRepository] and exposes it as async state the page watches.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/finance_summary.dart';
import 'finance_providers.dart';

class FinanceDashboardController extends AsyncNotifier<FinanceSummary> {
  @override
  Future<FinanceSummary> build() async {
    // Rebuilds whenever the challan repo changes (e.g. a challan is marked
    // paid on the Challan screen) so KPIs stay in sync.
    ref.watch(challanRepositoryProvider);
    final result = await ref.watch(feeReportRepositoryProvider).summary();
    return result.getOrElse((failure) => throw failure);
  }
}

final financeDashboardControllerProvider =
    AsyncNotifierProvider<FinanceDashboardController, FinanceSummary>(
      FinanceDashboardController.new,
    );
