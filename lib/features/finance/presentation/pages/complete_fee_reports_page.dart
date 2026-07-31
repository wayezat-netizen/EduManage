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
import '../../../../core/utils/money_format.dart';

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
      icon: Icons.assessment_rounded,
      action: widget.dedicatedView
          ? null
          : AppButton(
              label: 'Open Report',
              icon: Icons.open_in_new_rounded,
              onPressed: () {
                final base =
                    GoRouterState.of(context).uri.path.startsWith('/finance')
                    ? '/finance'
                    : '/admin';
                context.push(
                  '$base/reports-complete/view?report=${_report.index}',
                );
              },
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!widget.dedicatedView) ...[
            // Three long segment labels are wider than a phone, so the picker
            // scrolls sideways instead of overflowing its row.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<_Report>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: _Report.complete,
                    label: Text('Complete Finance Report'),
                    icon: Icon(Icons.summarize_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: _Report.detailed,
                    label: Text('Detailed Finance Report'),
                    icon: Icon(Icons.table_rows_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: _Report.studentPlan,
                    label: Text('Student Fee Plan'),
                    icon: Icon(Icons.person_rounded, size: 18),
                  ),
                ],
                selected: {_report},
                onSelectionChanged: (s) => setState(() => _report = s.first),
              ),
            ),
            const SizedBox(height: 20),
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
        final t = Theme.of(context).extension<AppTokens>()!;
        final s = r.summary;
        // The same twelve figures as before, split into the two questions they
        // answer — how much money, and how many challans — and rendered with
        // the shared [StatCard] so this report matches every other KPI surface
        // in the app instead of using a tile only this page knows about.
        // [StatCardGrid] reflows them 1-up on a phone and 3-up on a desktop.
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Label only, no description: the band is here to separate the
            // money tiles from the challan-count tiles, and a sentence under
            // each one just pushes the figures further down the page.
            PageSection(
              title: 'Money',
              child: StatCardGrid(
                maxColumns: 3,
                children: [
                  StatCard(
                    label: 'Total Expected (Grand Total)',
                    value: formatPkr(s.expected),
                    icon: Icons.request_quote_rounded,
                    tint: t.royal,
                    showChevron: false,
                  ),
                  StatCard(
                    label: 'Paid Fee',
                    value: formatPkr(s.collected),
                    icon: Icons.check_circle_rounded,
                    tint: t.green,
                    showChevron: false,
                  ),
                  StatCard(
                    label: 'Remaining Fee',
                    value: formatPkr(s.pending),
                    icon: Icons.hourglass_bottom_rounded,
                    tint: t.amber,
                    showChevron: false,
                  ),
                  StatCard(
                    label: 'Arrears',
                    value: formatPkr(s.arrears),
                    icon: Icons.history_rounded,
                    tint: t.amber,
                    caption: 'carried forward from an earlier month',
                    showChevron: false,
                  ),
                  StatCard(
                    label: 'Overdue',
                    value: formatPkr(s.overdue),
                    icon: Icons.report_problem_rounded,
                    tint: t.red,
                    caption: s.defaulters == 1
                        ? '1 defaulter'
                        : '${s.defaulters} defaulters',
                    showChevron: false,
                  ),
                  StatCard(
                    label: 'Collection Rate',
                    value: '${(s.collectionRate * 100).toStringAsFixed(0)}%',
                    icon: Icons.insights_rounded,
                    tint: t.royal,
                    showChevron: false,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            // Part Paid and Carried Forward are the two states a plain
            // paid/unpaid split hides, and both are exactly what a bursar
            // chases — which is why they get their own tiles here.
            PageSection(
              title: 'Installments',
              child: StatCardGrid(
                maxColumns: 3,
                children: [
                  StatCard(
                    label: 'Installments (Total)',
                    value: '${r.totalChallans}',
                    icon: Icons.receipt_long_rounded,
                    tint: t.royal,
                    showChevron: false,
                  ),
                  StatCard(
                    label: 'Installments Paid',
                    value: '${r.paidChallans}',
                    icon: Icons.task_alt_rounded,
                    tint: t.green,
                    showChevron: false,
                  ),
                  StatCard(
                    label: 'Installments Remaining',
                    value: '${r.remainingChallans}',
                    icon: Icons.pending_actions_rounded,
                    tint: t.amber,
                    showChevron: false,
                  ),
                  StatCard(
                    label: 'Part Paid',
                    value: '${r.partialChallans}',
                    icon: Icons.donut_large_rounded,
                    tint: t.amber,
                    showChevron: false,
                  ),
                  StatCard(
                    label: 'Carried Forward',
                    value: '${r.carriedForwardChallans}',
                    icon: Icons.move_down_rounded,
                    tint: t.violet,
                    showChevron: false,
                  ),
                  StatCard(
                    label: 'Defaulters',
                    value: '${s.defaulters}',
                    icon: Icons.person_off_rounded,
                    tint: t.red,
                    showChevron: false,
                  ),
                ],
              ),
            ),
          ],
        );
      },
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
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: true,
              label: Text('By Class'),
              icon: Icon(Icons.groups_rounded, size: 18),
            ),
            ButtonSegment(
              value: false,
              label: Text('By Student'),
              icon: Icon(Icons.person_rounded, size: 18),
            ),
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
      itemLabel: byClass ? 'classes' : 'students',
      emptyIcon: Icons.assessment_rounded,
      emptyTitle: 'No fee data',
      columns: [
        AppColumn(
          label: byClass ? 'Class' : 'Student',
          cell: (r) => NameCell(r.label),
          sortBy: (r) => r.label,
        ),
        AppColumn(
          label: byClass ? 'Challans' : 'Class',
          // A class name is a tag; a challan count is a plain value.
          cell: (r) =>
              byClass ? ValueCell(r.sublabel) : TagCell(r.sublabel ?? ''),
        ),
        AppColumn(
          label: 'Expected',
          numeric: true,
          cell: (r) => MoneyCell(r.summary.expected),
          sortBy: (r) => r.summary.expected,
        ),
        AppColumn(
          label: 'Collected',
          numeric: true,
          cell: (r) => Builder(
            builder: (context) => MoneyCell(
              r.summary.collected,
              tone: Theme.of(context).extension<AppTokens>()!.green,
            ),
          ),
          sortBy: (r) => r.summary.collected,
        ),
        AppColumn(
          label: 'Pending',
          numeric: true,
          cell: (r) =>
              MoneyCell(r.summary.pending, strong: true, dashWhenZero: true),
          sortBy: (r) => r.summary.pending,
        ),
        AppColumn(
          label: 'Collected %',
          numeric: true,
          cell: (r) => RateCell(r.summary.collectionRate),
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
        itemLabel: 'plans',
        emptyIcon: Icons.person_rounded,
        emptyTitle: 'No student plans',
        columns: [
          AppColumn(
            label: 'Student',
            cell: (p) => NameCell(p.studentName ?? '—'),
            sortBy: (p) => p.studentName ?? '',
          ),
          AppColumn(label: 'Class', cell: (p) => TagCell(p.className)),
          AppColumn(
            label: 'Base Total',
            numeric: true,
            cell: (p) => MoneyCell(p.baseTotal, strong: true),
            sortBy: (p) => p.baseTotal,
          ),
          AppColumn(
            label: 'Late Fee',
            numeric: true,
            cell: (p) => MoneyCell(p.lateFee, dashWhenZero: true),
          ),
          AppColumn(
            label: 'Installments',
            cell: (p) => ValueCell(p.installments?.toString()),
          ),
        ],
      ),
    );
  }
}
