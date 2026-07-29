/// Complete Fee Reports (audit §B.4) — the three sub-reports the reference site
/// exposes under this menu:
///   • Complete Finance Report — school-wide Paid/Remaining fees + installment
///     counts + grand total.
///   • Detailed Finance Report — the per-class / per-student breakdown.
///   • Student Fee Plan — each student's plan (base total + installments).
/// All derive from the live challans / plans so they track mark-paid + edits.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/fee_plan.dart';
import '../../domain/entities/finance_report.dart';
import '../controllers/fee_plan_controllers.dart';
import '../controllers/finance_report_providers.dart';
import '../finance_format.dart';

enum _Report { complete, detailed, studentPlan }

class CompleteFeeReportsPage extends ConsumerStatefulWidget {
  const CompleteFeeReportsPage({
    super.key,
    this.initialReportIndex = 0,
    this.dedicatedView = false,
  });

  /// Kept URL-friendly so each finance report can open on its own app page.
  final int initialReportIndex;
  final bool dedicatedView;

  @override
  ConsumerState<CompleteFeeReportsPage> createState() =>
      _CompleteFeeReportsPageState();
}

class _CompleteFeeReportsPageState
    extends ConsumerState<CompleteFeeReportsPage> {
  _Report _report = _Report.complete;

  @override
  void initState() {
    super.initState();
    if (widget.initialReportIndex >= 0 &&
        widget.initialReportIndex < _Report.values.length) {
      _report = _Report.values[widget.initialReportIndex];
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: widget.dedicatedView ? _titleFor(_report) : 'Complete Fee Reports',
      subtitle: widget.dedicatedView
          ? 'Dedicated finance report view.'
          : 'Choose a report, then open it in a dedicated view.',
      action: widget.dedicatedView
          ? null
          : FilledButton.icon(
              onPressed: () {
                final base = GoRouterState.of(context).uri.path.startsWith(
                  '/finance',
                )
                    ? '/finance'
                    : '/admin';
                context.push(
                  '$base/reports-complete/view?report=${_report.index}',
                );
              },
              icon: const Icon(Icons.open_in_new_rounded),
              label: const Text('Open Report'),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!widget.dedicatedView) ...[
            SegmentedButton<_Report>(
              segments: const [
                ButtonSegment(
                  value: _Report.complete,
                  label: Text('Complete Finance Report'),
                  icon: Icon(Icons.summarize_rounded),
                ),
                ButtonSegment(
                  value: _Report.detailed,
                  label: Text('Detailed Finance Report'),
                  icon: Icon(Icons.table_rows_rounded),
                ),
                ButtonSegment(
                  value: _Report.studentPlan,
                  label: Text('Student Fee Plan'),
                  icon: Icon(Icons.person_rounded),
                ),
              ],
              selected: {_report},
              onSelectionChanged: (s) => setState(() => _report = s.first),
            ),
            const SizedBox(height: 16),
          ],
          switch (_report) {
            _Report.complete => const _CompleteReport(),
            _Report.detailed => const _DetailedReport(),
            _Report.studentPlan => const _StudentPlanReport(),
          },
        ],
      ),
    );
  }

  String _titleFor(_Report report) => switch (report) {
    _Report.complete => 'Complete Finance Report',
    _Report.detailed => 'Detailed Finance Report',
    _Report.studentPlan => 'Student Fee Plan Report',
  };
}

// ── Complete Finance Report (grand totals + installments) ─────────────────────

class _CompleteReport extends ConsumerWidget {
  const _CompleteReport();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(completeFinanceReportProvider);
    return AsyncView<CompleteFinanceReport>(
      value: report,
      refresh: completeFinanceReportProvider,
      emptyIcon: Icons.assessment_rounded,
      emptyTitle: 'No fee data',
      builder: (r) {
        final s = r.summary;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                _Tile(
                  label: 'Total Expected (Grand Total)',
                  value: formatPkr(s.expected),
                ),
                _Tile(label: 'Paid Fee', value: formatPkr(s.collected)),
                _Tile(label: 'Remaining Fee', value: formatPkr(s.pending)),
                _Tile(
                  label: 'Installments (Total)',
                  value: '${r.totalChallans}',
                ),
                _Tile(label: 'Installments Paid', value: '${r.paidChallans}'),
                _Tile(
                  label: 'Installments Remaining',
                  value: '${r.remainingChallans}',
                ),
                // Part-settled and rolled-forward challans are the two states
                // a plain paid/unpaid split hides, and both are exactly what a
                // bursar chases.
                _Tile(
                  label: 'Part Paid',
                  value: '${r.partialChallans}',
                ),
                _Tile(
                  label: 'Carried Forward',
                  value: '${r.carriedForwardChallans}',
                ),
                _Tile(label: 'Arrears', value: formatPkr(s.arrears)),
                _Tile(label: 'Overdue', value: formatPkr(s.overdue)),
                _Tile(
                  label: 'Collection Rate',
                  value: '${(s.collectionRate * 100).toStringAsFixed(0)}%',
                ),
                _Tile(label: 'Defaulters', value: '${s.defaulters}'),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return SizedBox(
      width: 220,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: t.gray, fontSize: 12)),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                color: t.text,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Detailed Finance Report (per-class / per-student) ─────────────────────────

class _DetailedReport extends ConsumerStatefulWidget {
  const _DetailedReport();

  @override
  ConsumerState<_DetailedReport> createState() => _DetailedReportState();
}

class _DetailedReportState extends ConsumerState<_DetailedReport> {
  bool _byClass = true;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(
      _byClass ? feeByClassProvider : feeByStudentProvider,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('By Class')),
            ButtonSegment(value: false, label: Text('By Student')),
          ],
          selected: {_byClass},
          onSelectionChanged: (s) => setState(() => _byClass = s.first),
        ),
        const SizedBox(height: 16),
        AsyncView<List<NamedSummary>>(
          value: data,
          refresh: _byClass ? feeByClassProvider : feeByStudentProvider,
          emptyIcon: Icons.assessment_rounded,
          emptyTitle: 'No fee data',
          builder: (rows) => _ReportTable(rows: rows, byClass: _byClass),
        ),
      ],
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

// ── Student Fee Plan report ───────────────────────────────────────────────────

class _StudentPlanReport extends ConsumerWidget {
  const _StudentPlanReport();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(studentFeePlanControllerProvider);
    return AsyncView<List<FeePlan>>(
      value: plans,
      refresh: studentFeePlanControllerProvider,
      emptyIcon: Icons.person_rounded,
      emptyTitle: 'No student plans',
      builder: (list) => AppDataTable<FeePlan>(
        rows: list,
        initialSortColumn: 0,
        columns: [
          AppColumn(
            label: 'Student',
            cell: (p) => Text(p.studentName ?? '—'),
            sortBy: (p) => p.studentName ?? '',
          ),
          AppColumn(label: 'Class', cell: (p) => Text(p.className)),
          AppColumn(
            label: 'Base Total',
            numeric: true,
            cell: (p) => Text(formatPkr(p.baseTotal)),
            sortBy: (p) => p.baseTotal,
          ),
          AppColumn(
            label: 'Late Fee',
            numeric: true,
            cell: (p) => Text(formatPkr(p.lateFee)),
          ),
          AppColumn(
            label: 'Installments',
            cell: (p) => Text(p.installments?.toString() ?? '—'),
          ),
        ],
      ),
    );
  }
}
