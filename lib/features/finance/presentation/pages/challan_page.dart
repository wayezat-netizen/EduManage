/// Challan screen — lists all fee challans with status, and the two write
/// actions: mark a challan paid, and bulk-generate challans for a class.
/// Renders loading / empty / error states (screen DoD).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/fee_challan.dart';
import '../../domain/entities/finance_summary.dart';
// One door: every challan form, action and provider this page needs comes
// from the fee workflow module.
import '../fee_workflow.dart';
import '../finance_format.dart';

class ChallanPage extends ConsumerStatefulWidget {
  const ChallanPage({super.key});

  @override
  ConsumerState<ChallanPage> createState() => _ChallanPageState();
}

class _ChallanPageState extends ConsumerState<ChallanPage> {
  String _query = '';
  String? _status;
  String? _className;
  bool _busy = false;

  /// Month end lives in [fee_workflow] so the banner, this button and any
  /// future scheduler all run exactly the same sequence.
  Future<void> _runMonthEnd() async {
    setState(() => _busy = true);
    try {
      final summary = await runMonthEnd(ref);
      if (mounted) AppSnackbar.success(context, summary);
    } catch (e) {
      if (mounted) AppSnackbar.error(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Client-side filter over the already-loaded rows — no data/behaviour
  /// change, just which of the same rows are shown.
  bool _matches(FeeChallan c) {
    if (_query.isNotEmpty) {
      final haystack = [
        c.challanNo ?? c.id,
        c.studentName,
        c.className,
        c.title,
      ].join(' ').toLowerCase();
      if (!haystack.contains(_query)) return false;
    }
    if (_className != null && c.className != _className) return false;
    if (_status != null) {
      final matchesStatus = switch (_status!) {
        'paid' => c.isSettled && c.status != FeeStatus.carriedOver,
        'partial' => c.isPartiallyPaid,
        'overdue' => c.isOverdue,
        'carriedOver' => c.status == FeeStatus.carriedOver,
        // 'unpaid' — still owed, not yet late, and not already rolled forward.
        _ => !c.isSettled && !c.isOverdue && c.status != FeeStatus.carriedOver,
      };
      if (!matchesStatus) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final challans = ref.watch(challanControllerProvider);

    return PageScaffold(
      title: 'Fee Challans',
      subtitle: 'Issue, track, and settle student fee challans.',
      actions: [
        OutlinedButton.icon(
          onPressed: _openPrintClassDialog,
          icon: const Icon(Icons.print_outlined),
          label: const Text('Print Challan For Class'),
        ),
        OutlinedButton.icon(
          onPressed: _busy ? null : _runMonthEnd,
          icon: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.event_repeat_rounded),
          label: const Text('Run Month End'),
        ),
        FilledButton.icon(
          onPressed: _openGenerateDialog,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Generate Challans'),
        ),
      ],
      child: challans.when(
        loading: () => const Padding(
          padding: EdgeInsets.only(top: 64),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load challans',
          message: error is Failure ? error.message : error.toString(),
          action: FilledButton(
            onPressed: () => ref.invalidate(challanControllerProvider),
            child: const Text('Retry'),
          ),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.receipt_long_rounded,
              title: 'No challans yet',
              message: 'Generate challans for a class to get started.',
            );
          }
          final classes = {for (final c in list) c.className}.toList()..sort();
          final filtered = list.where(_matches).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Tells you the month is unbilled instead of waiting for someone
              // to remember the button above.
              const MonthEndBanner(),
              // Reads the rows currently in view, so narrowing to one class or
              // to "Overdue" re-prices the strip — the numbers always describe
              // what is on screen.
              _CollectionsStrip(challans: filtered),
              const SizedBox(height: 16),
              _ChallanTable(
                challans: filtered,
                emptyTitle: 'No matching challans',
                emptyMessage: 'Nothing matches your search or filters.',
                header: AppToolbar(
                  search: AppSearchField(
                    hintText: 'Search by student, challan no, class or title…',
                    onChanged: (v) =>
                        setState(() => _query = v.trim().toLowerCase()),
                  ),
                  filters: [
                    AppFilterDropdown<String>(
                      label: 'Status',
                      value: _status,
                      allLabel: 'All statuses',
                      items: const [
                        ('unpaid', 'Unpaid'),
                        ('partial', 'Part paid'),
                        ('paid', 'Paid'),
                        ('overdue', 'Overdue'),
                        ('carriedOver', 'Carried forward'),
                      ],
                      onChanged: (v) => setState(() => _status = v),
                    ),
                    AppFilterDropdown<String>(
                      label: 'Class',
                      value: _className,
                      allLabel: 'All classes',
                      items: [for (final c in classes) (c, c)],
                      onChanged: (v) => setState(() => _className = v),
                    ),
                  ],
                  trailing: [
                    AppResultCount(
                      shown: filtered.length,
                      total: list.length,
                      noun: 'challan',
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openGenerateDialog() => openGenerateChallansForm(context);

  Future<void> _openPrintClassDialog() async {
    await showDialog<void>(
      context: context,
      builder: (_) => const _PrintClassDialog(),
    );
  }
}

/// The money line above the table: what is billed, what came in, what is
/// still out — plus a collection bar that makes the ratio readable at a
/// glance instead of leaving it to be inferred from two rupee figures.
///
/// Purely derived from the rows already on screen via the same
/// [FinanceSummary] the dashboard and reports use, so there is no second
/// definition of "collected" to drift.
class _CollectionsStrip extends StatelessWidget {
  const _CollectionsStrip({required this.challans});

  final List<FeeChallan> challans;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final s = FinanceSummary.fromChallans(challans);
    final rate = s.collectionRate.clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, c) {
        final stacked = c.maxWidth < 880;
        final tiles = [
          _MoneyTile(
            label: 'Billed',
            value: formatPkr(s.expected),
            icon: Icons.request_quote_rounded,
            tone: t.royal,
          ),
          _MoneyTile(
            label: 'Collected',
            value: formatPkr(s.collected),
            icon: Icons.check_circle_rounded,
            tone: t.green,
          ),
          _MoneyTile(
            label: 'Outstanding',
            value: formatPkr(s.pending),
            icon: Icons.hourglass_bottom_rounded,
            tone: t.amber,
            footnote: s.arrears > 0
                ? '${formatPkr(s.arrears)} carried forward'
                : null,
          ),
          _MoneyTile(
            label: 'Overdue',
            value: formatPkr(s.overdue),
            icon: Icons.warning_amber_rounded,
            tone: t.red,
            footnote: s.defaulters == 0
                ? 'no defaulters'
                : '${s.defaulters} '
                      '${s.defaulters == 1 ? "defaulter" : "defaulters"}',
          ),
        ];

        return AppCard(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (stacked)
                Wrap(spacing: 24, runSpacing: 16, children: tiles)
              else
                Row(
                  children: [
                    for (var i = 0; i < tiles.length; i++) ...[
                      if (i > 0)
                        Container(
                          width: 1,
                          height: 42,
                          margin: const EdgeInsets.symmetric(horizontal: 20),
                          color: t.border,
                        ),
                      Expanded(child: tiles[i]),
                    ],
                  ],
                ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Text(
                    '${(rate * 100).toStringAsFixed(0)}% collected',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: t.text,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${s.partiallyPaid} part paid · '
                    '${challans.length} challan'
                    '${challans.length == 1 ? "" : "s"}',
                    style: TextStyle(fontSize: 11.5, color: t.gray),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Animates when a payment lands, so settling a challan is
              // visibly felt rather than only reflected in a number.
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: rate),
                duration: const Duration(milliseconds: 520),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: v,
                    minHeight: 7,
                    backgroundColor: t.bg2,
                    valueColor: AlwaysStoppedAnimation(
                      v >= 0.75
                          ? t.green
                          : (v >= 0.4 ? t.amber : t.red),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MoneyTile extends StatelessWidget {
  const _MoneyTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.tone,
    this.footnote,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color tone;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tone.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 17, color: tone),
        ),
        const SizedBox(width: 11),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w700,
                  color: t.gray,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: t.text,
                ),
              ),
              if (footnote != null)
                Text(
                  footnote!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, color: t.grayLt),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChallanTable extends ConsumerWidget {
  const _ChallanTable({
    required this.challans,
    this.header,
    this.emptyTitle = 'No challans',
    this.emptyMessage,
  });

  final List<FeeChallan> challans;
  final Widget? header;
  final String emptyTitle;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppDataTable<FeeChallan>(
      rows: challans,
      initialSortColumn: 6, // due date
      header: header,
      emptyIcon: Icons.filter_alt_off_rounded,
      emptyTitle: emptyTitle,
      emptyMessage: emptyMessage,
      columns: [
        AppColumn(
          label: 'Challan No',
          cell: (c) => Text(c.challanNo ?? c.id),
          sortBy: (c) => c.challanNo ?? c.id,
        ),
        AppColumn(
          label: 'Student',
          cell: (c) => Text(c.studentName),
          sortBy: (c) => c.studentName,
        ),
        AppColumn(
          label: 'Class',
          cell: (c) => Text(c.className),
          sortBy: (c) => c.className,
        ),
        AppColumn(label: 'Title', cell: (c) => Text(c.title)),
        AppColumn(
          label: 'Installment',
          cell: (c) => Text(
            c.installmentNumber == null ? '—' : '#${c.installmentNumber}',
          ),
        ),
        AppColumn(
          label: 'Payable',
          numeric: true,
          // Own amount plus anything rolled forward — what is actually due.
          cell: (c) => Builder(
            builder: (context) {
              final t = Theme.of(context).extension<AppTokens>()!;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(formatPkr(c.payable)),
                  if (c.arrears > 0)
                    Text(
                      'incl. ${formatPkr(c.arrears)} arrears',
                      style: TextStyle(fontSize: 10.5, color: t.amber),
                    ),
                ],
              );
            },
          ),
          sortBy: (c) => c.payable,
        ),
        AppColumn(
          label: 'Paid',
          numeric: true,
          // A settlement bar makes a part payment legible at a glance — a bare
          // rupee figure forces the reader to divide two numbers in their head.
          cell: (c) => Builder(
            builder: (context) {
              final t = Theme.of(context).extension<AppTokens>()!;
              final ratio = c.payable <= 0
                  ? 0.0
                  : (c.received / c.payable).clamp(0.0, 1.0);
              if (c.received == 0) {
                return Text('—', style: TextStyle(color: t.grayLt));
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(formatPkr(c.received)),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 62,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: ratio),
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOut,
                        builder: (context, v, _) => LinearProgressIndicator(
                          value: v,
                          minHeight: 4,
                          backgroundColor: t.bg2,
                          valueColor: AlwaysStoppedAnimation(
                            c.isSettled ? t.green : t.amber,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          // Sort on the same figure the cell shows, or a legacy paid-in-full
          // row (no payment record) would sort as zero.
          sortBy: (c) => c.received,
        ),
        AppColumn(
          label: 'Balance',
          numeric: true,
          // The number the reader is looking for — given weight and, when
          // overdue, colour.
          cell: (c) => Builder(
            builder: (context) {
              final t = Theme.of(context).extension<AppTokens>()!;
              if (c.balance == 0) {
                return Text('—', style: TextStyle(color: t.grayLt));
              }
              return Text(
                formatPkr(c.balance),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: c.isOverdue ? t.red : t.text,
                ),
              );
            },
          ),
          sortBy: (c) => c.balance,
        ),
        AppColumn(
          label: 'Due Date',
          cell: (c) => Text(formatDate(c.dueDate)),
          sortBy: (c) => c.dueDate,
        ),
        AppColumn(
          label: 'Status',
          cell: (c) => StatusBadge.forStatus(c.settlementStatus),
        ),
        AppColumn(
          label: '',
          cell: (c) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (c.balance > 0 && c.status != FeeStatus.carriedOver)
                TextButton(
                  onPressed: () => openRecordPaymentPage(context, c),
                  child: const Text('Receive'),
                ),
              IconButton(
                tooltip: 'Payment history',
                icon: const Icon(Icons.receipt_rounded, size: 18),
                onPressed: () => openChallanLedgerPage(context, c),
              ),
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined, size: 18),
                onPressed: () => openEditChallanForm(context, c),
              ),
              IconButton(
                tooltip: 'Print',
                icon: const Icon(Icons.print_outlined, size: 18),
                onPressed: () => showChallanPrintPreview(context, [c]),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Print preview ────────────────────────────────────────────────────────────

/// Opens the supplied bank-challan artwork on its own printable page.
Future<void> showChallanPrintPreview(
  BuildContext context,
  List<FeeChallan> challans,
) {
  if (challans.isEmpty) return Future.value();
  final path = GoRouterState.of(context).uri.path;
  final shell = path.startsWith('/finance') ? '/finance' : '/admin';
  return context.push(
    '$shell/challans/print?id=${Uri.encodeQueryComponent(challans.first.id)}',
  );
}

// ── Bulk "Print Challan For Class" ───────────────────────────────────────────

class _PrintClassDialog extends ConsumerStatefulWidget {
  const _PrintClassDialog();

  @override
  ConsumerState<_PrintClassDialog> createState() => _PrintClassDialogState();
}

class _PrintClassDialogState extends ConsumerState<_PrintClassDialog> {
  String? _className;

  @override
  Widget build(BuildContext context) {
    final challans = ref.watch(challanControllerProvider).valueOrNull ?? [];
    final classes = {for (final c in challans) c.className}.toList()..sort();
    return AppDialog(
      title: 'Print Challan For Class',
      width: 360,
      content: DropdownButtonFormField<String>(
        initialValue: _className,
        decoration: const InputDecoration(labelText: 'Class', isDense: true),
        items: [
          for (final c in classes) DropdownMenuItem(value: c, child: Text(c)),
        ],
        onChanged: (v) => setState(() => _className = v),
      ),
      actions: [
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.of(context).pop(),
        ),
        AppButton(
          label: 'Preview',
          onPressed: _className == null
              ? null
              : () {
                  final path = GoRouterState.of(context).uri.path;
                  final shell = path.startsWith('/finance')
                      ? '/finance'
                      : '/admin';
                  Navigator.of(context).pop();
                  context.push(
                    '$shell/challans/print?class=${Uri.encodeQueryComponent(_className!)}',
                  );
                },
        ),
      ],
    );
  }
}
