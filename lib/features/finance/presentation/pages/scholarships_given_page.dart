/// Scholarships Given — the approval queue (audit §B.4 step 2). Filter by
/// status; Approve/Reject each pending award through a [ConfirmDialog] (audit
/// Part-E decision 3: never a bare unconfirmed action).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/scholarship.dart';
import '../../domain/entities/fee_plan.dart';
import '../controllers/scholarship_controller.dart';
import '../controllers/fee_plan_controllers.dart';
import '../../../../core/utils/money_format.dart';
import 'scholarship_page.dart' show scholarshipValueLabel;

class ScholarshipsGivenPage extends ConsumerStatefulWidget {
  const ScholarshipsGivenPage({super.key});

  @override
  ConsumerState<ScholarshipsGivenPage> createState() =>
      _ScholarshipsGivenPageState();
}

/// null = all statuses.
class _ScholarshipsGivenPageState extends ConsumerState<ScholarshipsGivenPage> {
  String? _filter;

  @override
  Widget build(BuildContext context) {
    final scholarships = ref.watch(scholarshipControllerProvider);
    // Counts come off the rows already loaded, so each tab says how much work
    // sits behind it before you open it.
    final all = scholarships.valueOrNull ?? const <Scholarship>[];
    return PageScaffold(
      title: 'Scholarships Given',
      subtitle: 'Review, approve, or reject awarded scholarships.',
      icon: Icons.fact_check_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatusFilter(
            selected: _filter,
            scholarships: all,
            onChanged: (v) => setState(() => _filter = v),
          ),
          const SizedBox(height: 20),
          AsyncView<List<Scholarship>>(
            value: scholarships,
            refresh: scholarshipControllerProvider,
            emptyIcon: Icons.fact_check_rounded,
            emptyTitle: 'No scholarships to review',
            builder: (list) {
              final filtered = _filter == null
                  ? list
                  : list.where((s) => s.status == _filter).toList();
              if (filtered.isEmpty) {
                return const EmptyState(
                  icon: Icons.filter_alt_off_rounded,
                  title: 'None match this filter',
                );
              }
              return _Table(rows: filtered);
            },
          ),
        ],
      ),
    );
  }
}

/// The status tabs. Themed to the app's tokens rather than left on Material's
/// default chip, so the selected state is the same brand pill the sidebar and
/// pager use — and each tab carries its own count.
class _StatusFilter extends StatelessWidget {
  const _StatusFilter({
    required this.selected,
    required this.scholarships,
    required this.onChanged,
  });

  final String? selected;
  final List<Scholarship> scholarships;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    const options = <(String?, String)>[
      (null, 'All'),
      (ScholarshipStatus.pending, 'Pending'),
      (ScholarshipStatus.approved, 'Approved'),
      (ScholarshipStatus.rejected, 'Rejected'),
    ];
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final (value, label) in options)
          _FilterPill(
            label: label,
            count: value == null
                ? scholarships.length
                : scholarships.where((s) => s.status == value).length,
            selected: selected == value,
            onTap: () => onChanged(value),
          ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? t.royal : t.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: selected ? t.royal : t.border2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : t.text,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.22)
                      : t.bg2,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : t.gray,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Table extends ConsumerWidget {
  const _Table({required this.rows});

  final List<Scholarship> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(studentFeePlanControllerProvider).valueOrNull ?? [];
    final classPlans =
        ref.watch(classFeePlanControllerProvider).valueOrNull ?? [];
    return AppDataTable<Scholarship>(
      rows: rows,
      initialSortColumn: 0,
      itemLabel: 'awards',
      emptyIcon: Icons.fact_check_rounded,
      emptyTitle: 'No scholarships to review',
      columns: [
        AppColumn(
          label: 'Sr#',
          cell: (s) => ValueCell(_serial(s), muted: true),
          sortBy: (s) => _serial(s),
        ),
        AppColumn(
          label: 'Name',
          // The class the award belongs to rides along under the name rather
          // than claiming a column of its own.
          cell: (s) => NameCell(s.studentName, subtitle: s.className),
          sortBy: (s) => s.studentName,
        ),
        AppColumn(
          label: 'Roll No.',
          cell: (s) => ValueCell('ADM-${_serial(s).padLeft(3, '0')}'),
        ),
        AppColumn(label: 'Type', cell: (s) => TagCell(s.type.label)),
        AppColumn(
          label: 'Scholarship %',
          cell: (s) => ValueCell(s.percentLabel),
        ),
        AppColumn(
          label: 'Discounted Amount',
          numeric: true,
          cell: (s) => Builder(
            builder: (context) => MoneyCell(
              _discountFor(s, plans, classPlans),
              strong: true,
              tone: Theme.of(context).extension<AppTokens>()!.green,
            ),
          ),
        ),
        AppColumn(
          label: 'Awarded',
          cell: (s) => ValueCell(formatDate(s.awardedDate), muted: true),
          sortBy: (s) => s.awardedDate,
        ),
        AppColumn(
          label: 'Status',
          cell: (s) => StatusBadge.forStatus(s.status),
        ),
        AppColumn(
          label: 'Actions',
          cell: (s) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              RowActions([
                RowAction(
                  icon: Icons.visibility_outlined,
                  tooltip: 'View details',
                  onPressed: () =>
                      _view(context, s, _discountFor(s, plans, classPlans)),
                ),
              ]),
              if (s.status == ScholarshipStatus.pending) ...[
                TextButton(
                  onPressed: () =>
                      _decide(context, ref, s, ScholarshipStatus.approved),
                  child: const Text('Approve'),
                ),
                TextButton(
                  onPressed: () =>
                      _decide(context, ref, s, ScholarshipStatus.rejected),
                  child: const Text('Reject'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _decide(
    BuildContext context,
    WidgetRef ref,
    Scholarship s,
    String status,
  ) async {
    final approving = status == ScholarshipStatus.approved;
    final ok = await ConfirmDialog.show(
      context,
      title: approving ? 'Approve scholarship?' : 'Reject scholarship?',
      message:
          '${s.type.label} scholarship for ${s.studentName} (${scholarshipValueLabel(s)}) will be ${approving ? 'approved' : 'rejected'}.',
      confirmLabel: approving ? 'Approve' : 'Reject',
      destructive: !approving,
    );
    if (!ok) return;
    await ref
        .read(scholarshipControllerProvider.notifier)
        .updateStatus(s.id, status);
  }

  String _serial(Scholarship scholarship) =>
      (int.tryParse(scholarship.studentId.replaceAll(RegExp(r'[^0-9]'), '')) ??
              0)
          .toString();

  double _discountFor(
    Scholarship scholarship,
    List<FeePlan> plans,
    List<FeePlan> classPlans,
  ) {
    final plan = plans.cast<FeePlan?>().firstWhere(
      (p) => p?.studentId == scholarship.studentId,
      orElse: () => classPlans.cast<FeePlan?>().firstWhere(
        (p) => p?.className == scholarship.className,
        orElse: () => null,
      ),
    );
    if (scholarship.amount != null) return scholarship.amount!;
    final target = switch (scholarship.scope) {
      ScholarshipScope.tuitionOnly => plan?.tuition ?? 0,
      ScholarshipScope.admissionOnly => plan?.admission ?? 0,
      ScholarshipScope.both => (plan?.tuition ?? 0) + (plan?.admission ?? 0),
    };
    return target * (scholarship.percentage ?? 0) / 100;
  }

  Future<void> _view(
    BuildContext context,
    Scholarship scholarship,
    double discount,
  ) => showDialog<void>(
    context: context,
    builder: (_) => AppDialog(
      title: 'Scholarship Details',
      icon: Icons.volunteer_activism_rounded,
      // The same six facts, but laid out as a labelled record rather than six
      // sentences, so a value can be found without reading the whole card.
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DetailRow('Student', scholarship.studentName),
          _DetailRow('Class', scholarship.className),
          _DetailRow('Type', scholarship.type.label),
          _DetailRow('Scholarship on', scholarship.scope.label),
          _DetailRow('Discounted amount', formatPkr(discount), emphasis: true),
          _DetailRow('Status', scholarship.status, badge: true),
        ],
      ),
      actions: [
        AppButton(
          label: 'Close',
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}

/// One `label · value` line of the details dialog, with a hairline rule
/// between rows so the pairs stay readable as the list grows.
class _DetailRow extends StatelessWidget {
  const _DetailRow(
    this.label,
    this.value, {
    this.emphasis = false,
    this.badge = false,
  });

  final String label;
  final String value;
  final bool emphasis;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: TextStyle(fontSize: 12.5, color: t.gray)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: badge
                ? Align(
                    alignment: Alignment.centerRight,
                    child: StatusBadge.forStatus(value),
                  )
                : Text(
                    value,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: emphasis ? 14.5 : 13,
                      fontWeight: emphasis ? FontWeight.w800 : FontWeight.w600,
                      color: emphasis ? t.green : t.text,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
