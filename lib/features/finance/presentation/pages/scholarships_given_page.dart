/// Scholarships Given — the approval queue (audit §B.4 step 2). Filter by
/// status; Approve/Reject each pending award through a [ConfirmDialog] (audit
/// Part-E decision 3: never a bare unconfirmed action).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/scholarship.dart';
import '../../domain/entities/fee_plan.dart';
import '../controllers/scholarship_controller.dart';
import '../controllers/fee_plan_controllers.dart';
import '../finance_format.dart';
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
    return PageScaffold(
      title: 'Scholarships Given',
      subtitle: 'Review, approve, or reject awarded scholarships.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatusFilter(
            selected: _filter,
            onChanged: (v) => setState(() => _filter = v),
          ),
          const SizedBox(height: 16),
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

class _StatusFilter extends StatelessWidget {
  const _StatusFilter({required this.selected, required this.onChanged});

  final String? selected;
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
      spacing: 8,
      children: [
        for (final (value, label) in options)
          ChoiceChip(
            label: Text(label),
            selected: selected == value,
            onSelected: (_) => onChanged(value),
          ),
      ],
    );
  }
}

class _Table extends ConsumerWidget {
  const _Table({required this.rows});

  final List<Scholarship> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(studentFeePlanControllerProvider).valueOrNull ?? [];
    final classPlans = ref.watch(classFeePlanControllerProvider).valueOrNull ?? [];
    return AppDataTable<Scholarship>(
      rows: rows,
      initialSortColumn: 0,
      columns: [
        AppColumn(
          label: 'Sr#',
          cell: (s) => Text(_serial(s)),
          sortBy: (s) => _serial(s),
        ),
        AppColumn(
          label: 'Name',
          cell: (s) => Text(s.studentName),
          sortBy: (s) => s.studentName,
        ),
        AppColumn(label: 'Roll No.', cell: (s) => Text('ADM-${_serial(s).padLeft(3, '0')}')),
        AppColumn(label: 'Type', cell: (s) => Text(s.type.label)),
        AppColumn(label: 'Scholarship %', cell: (s) => Text(s.percentLabel)),
        AppColumn(
          label: 'Discounted Amount',
          numeric: true,
          cell: (s) => Text(formatPkr(_discountFor(s, plans, classPlans))),
        ),
        AppColumn(
          label: 'Awarded',
          cell: (s) => Text(formatDate(s.awardedDate)),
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
              IconButton(
                tooltip: 'View details',
                icon: const Icon(Icons.visibility_outlined, size: 18),
                onPressed: () =>
                    _view(context, s, _discountFor(s, plans, classPlans)),
              ),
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
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Student: ${scholarship.studentName}'),
          Text('Class: ${scholarship.className}'),
          Text('Type: ${scholarship.type.label}'),
          Text('Scholarship on: ${scholarship.scope.label}'),
          Text('Discounted amount: ${formatPkr(discount)}'),
          Text('Status: ${scholarship.status}'),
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
