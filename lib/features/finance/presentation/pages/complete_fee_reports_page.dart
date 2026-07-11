/// Complete Fee Reports — the school-wide fee breakdown (audit §B.4 "Complete
/// Finance Report" + "Detailed Finance Report"), switchable between a per-class
/// and a per-student view. Reuses [FinanceSummary]'s aggregation via the report
/// repository.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/finance_report.dart';
import '../controllers/finance_report_providers.dart';
import '../finance_format.dart';

enum _ReportView { byClass, byStudent }

class CompleteFeeReportsPage extends ConsumerStatefulWidget {
  const CompleteFeeReportsPage({super.key});

  @override
  ConsumerState<CompleteFeeReportsPage> createState() =>
      _CompleteFeeReportsPageState();
}

class _CompleteFeeReportsPageState
    extends ConsumerState<CompleteFeeReportsPage> {
  _ReportView _view = _ReportView.byClass;

  @override
  Widget build(BuildContext context) {
    final byClass = _view == _ReportView.byClass;
    final data = ref.watch(byClass ? feeByClassProvider : feeByStudentProvider);
    return PageScaffold(
      title: 'Complete Fee Reports',
      subtitle: 'Expected vs. collected, broken down across the school.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<_ReportView>(
            segments: const [
              ButtonSegment(
                value: _ReportView.byClass,
                label: Text('By Class'),
                icon: Icon(Icons.groups_rounded),
              ),
              ButtonSegment(
                value: _ReportView.byStudent,
                label: Text('By Student'),
                icon: Icon(Icons.person_rounded),
              ),
            ],
            selected: {_view},
            onSelectionChanged: (s) => setState(() => _view = s.first),
          ),
          const SizedBox(height: 16),
          AsyncView<List<NamedSummary>>(
            value: data,
            refresh: byClass ? feeByClassProvider : feeByStudentProvider,
            emptyIcon: Icons.assessment_rounded,
            emptyTitle: 'No fee data',
            builder: (rows) => _ReportTable(rows: rows, byClass: byClass),
          ),
        ],
      ),
    );
  }
}

class _ReportTable extends StatelessWidget {
  const _ReportTable({required this.rows, required this.byClass});

  final List<NamedSummary> rows;
  final bool byClass;

  @override
  Widget build(BuildContext context) {
    return AppDataTable<NamedSummary>(
      rows: rows,
      initialSortColumn: 0,
      columns: [
        AppColumn(
          label: byClass ? 'Class' : 'Student',
          cell: (r) => Text(r.label),
          sortBy: (r) => r.label,
        ),
        AppColumn(
          label: byClass ? 'Challans' : 'Class',
          cell: (r) => Text(r.sublabel ?? '—'),
        ),
        AppColumn(
          label: 'Expected',
          numeric: true,
          cell: (r) => Text(formatPkr(r.summary.expected)),
          sortBy: (r) => r.summary.expected,
        ),
        AppColumn(
          label: 'Collected',
          numeric: true,
          cell: (r) => Text(formatPkr(r.summary.collected)),
          sortBy: (r) => r.summary.collected,
        ),
        AppColumn(
          label: 'Pending',
          numeric: true,
          cell: (r) => Text(formatPkr(r.summary.pending)),
          sortBy: (r) => r.summary.pending,
        ),
        AppColumn(
          label: 'Collected %',
          numeric: true,
          cell: (r) =>
              Text('${(r.summary.collectionRate * 100).toStringAsFixed(0)}%'),
          sortBy: (r) => r.summary.collectionRate,
        ),
      ],
    );
  }
}
