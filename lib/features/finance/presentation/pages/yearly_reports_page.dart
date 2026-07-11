/// Yearly Reports — one summary row per academic year (audit §B.4 "Yearly
/// Reports": Total Expected Income / Income Till Now / Remaining).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/finance_report.dart';
import '../controllers/finance_report_providers.dart';
import '../finance_format.dart';

class YearlyReportsPage extends ConsumerWidget {
  const YearlyReportsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(yearlyReportProvider);
    return PageScaffold(
      title: 'Yearly Reports',
      subtitle: 'Fee income summarised per academic year.',
      child: AsyncView<List<YearlySummary>>(
        value: data,
        refresh: yearlyReportProvider,
        emptyIcon: Icons.calendar_month_rounded,
        emptyTitle: 'No yearly data',
        builder: (rows) => AppDataTable<YearlySummary>(
          rows: rows,
          initialSortColumn: 0,
          initialSortAscending: false,
          columns: [
            AppColumn(
              label: 'Academic Year',
              cell: (r) => Text(r.year),
              sortBy: (r) => r.year,
            ),
            AppColumn(
              label: 'Total Expected',
              numeric: true,
              cell: (r) => Text(formatPkr(r.expected)),
              sortBy: (r) => r.expected,
            ),
            AppColumn(
              label: 'Income Till Now',
              numeric: true,
              cell: (r) => Text(formatPkr(r.collected)),
              sortBy: (r) => r.collected,
            ),
            AppColumn(
              label: 'Remaining',
              numeric: true,
              cell: (r) => Text(formatPkr(r.remaining)),
              sortBy: (r) => r.remaining,
            ),
            AppColumn(
              label: 'Collected %',
              numeric: true,
              cell: (r) =>
                  Text('${(r.collectionRate * 100).toStringAsFixed(0)}%'),
              sortBy: (r) => r.collectionRate,
            ),
          ],
        ),
      ),
    );
  }
}
