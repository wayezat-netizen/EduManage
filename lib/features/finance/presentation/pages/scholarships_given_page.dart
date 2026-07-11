/// Scholarships Given — the approval queue (audit §B.4 step 2). Filter by
/// status; Approve/Reject each pending award through a [ConfirmDialog] (audit
/// Part-E decision 3: never a bare unconfirmed action).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/scholarship.dart';
import '../controllers/scholarship_controller.dart';
import '../finance_format.dart';
import 'scholarship_page.dart' show scholarshipValueLabel;

class ScholarshipsGivenPage extends ConsumerStatefulWidget {
  const ScholarshipsGivenPage({super.key});

  @override
  ConsumerState<ScholarshipsGivenPage> createState() =>
      _ScholarshipsGivenPageState();
}

/// null = all statuses.
class _ScholarshipsGivenPageState
    extends ConsumerState<ScholarshipsGivenPage> {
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
    return AppDataTable<Scholarship>(
      rows: rows,
      initialSortColumn: 0,
      columns: [
        AppColumn(
          label: 'Student',
          cell: (s) => Text(s.studentName),
          sortBy: (s) => s.studentName,
        ),
        AppColumn(label: 'Type', cell: (s) => Text(s.type.label)),
        AppColumn(label: 'Applies To', cell: (s) => Text(s.scope.label)),
        AppColumn(
          label: 'Value',
          numeric: true,
          cell: (s) => Text(scholarshipValueLabel(s)),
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
          label: '',
          cell: (s) => s.status == ScholarshipStatus.pending
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () => _decide(
                        context,
                        ref,
                        s,
                        ScholarshipStatus.approved,
                      ),
                      child: const Text('Approve'),
                    ),
                    TextButton(
                      onPressed: () => _decide(
                        context,
                        ref,
                        s,
                        ScholarshipStatus.rejected,
                      ),
                      child: const Text('Reject'),
                    ),
                  ],
                )
              : const SizedBox.shrink(),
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
}
