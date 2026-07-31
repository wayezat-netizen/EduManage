/// Yearly Reports — one summary row per academic year (audit §B.4 "Yearly
/// Reports": Total Expected Income / Income Till Now / Remaining).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/finance_report.dart';
import '../controllers/finance_report_providers.dart';

class YearlyReportsPage extends ConsumerWidget {
  const YearlyReportsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(yearlyReportProvider);
    return PageScaffold(
      title: 'Yearly Reports',
      subtitle: 'Fee income summarised per academic year.',
      icon: Icons.calendar_month_rounded,
      child: AsyncView<List<YearlySummary>>(
        value: data,
        refresh: yearlyReportProvider,
        emptyIcon: Icons.calendar_month_rounded,
        emptyTitle: 'No yearly data',
        builder: (rows) => AppDataTable<YearlySummary>(
          rows: rows,
          initialSortColumn: 0,
          initialSortAscending: false,
          itemLabel: 'years',
          emptyIcon: Icons.calendar_month_rounded,
          emptyTitle: 'No yearly data',
          columns: [
            AppColumn(
              label: 'Academic Year',
              cell: (r) => NameCell(r.year),
              sortBy: (r) => r.year,
            ),
            AppColumn(
              label: 'Total Expected',
              numeric: true,
              cell: (r) => MoneyCell(r.expected),
              sortBy: (r) => r.expected,
            ),
            AppColumn(
              label: 'Income Till Now',
              numeric: true,
              cell: (r) => Builder(
                builder: (context) => MoneyCell(
                  r.collected,
                  tone: Theme.of(context).extension<AppTokens>()!.green,
                ),
              ),
              sortBy: (r) => r.collected,
            ),
            AppColumn(
              label: 'Remaining',
              numeric: true,
              cell: (r) =>
                  MoneyCell(r.remaining, strong: true, dashWhenZero: true),
              sortBy: (r) => r.remaining,
            ),
            AppColumn(
              label: 'Collected %',
              numeric: true,
              cell: (r) => RateCell(r.collectionRate),
              sortBy: (r) => r.collectionRate,
            ),
          ],
        ),
      ),
    );
  }
}
