/// Transferred (IN) and Transferred (OUT) views (audit §B.2). IN lists incoming
/// transfers with an "Add" action that finalises them into a student; OUT is a
/// read-only log of students transferred to other branches.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/student_transfer.dart';
import '../controllers/student_providers.dart';

String _fmt(DateTime d) => '${d.day}/${d.month}/${d.year}';

class TransferredInPage extends ConsumerWidget {
  const TransferredInPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transfers = ref.watch(transfersProvider);
    return PageScaffold(
      title: 'Transferred (In)',
      subtitle: 'Incoming branch transfers — finalise with Add to enrol.',
      action: FilledButton.icon(
        onPressed: () => _addIncoming(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Incoming'),
      ),
      child: AsyncView<List<StudentTransfer>>(
        value: transfers,
        refresh: transfersProvider,
        emptyIcon: Icons.login_rounded,
        emptyTitle: 'No incoming transfers',
        builder: (all) {
          final rows = all
              .where((t) => t.direction == TransferDirection.inbound)
              .toList();
          if (rows.isEmpty) {
            return const EmptyState(
              icon: Icons.login_rounded,
              title: 'No incoming transfers',
            );
          }
          return AppDataTable<StudentTransfer>(
            rows: rows,
            columns: [
              AppColumn(label: 'Student', cell: (t) => Text(t.studentName)),
              AppColumn(label: 'From Branch', cell: (t) => Text(t.branchName)),
              AppColumn(label: 'Class', cell: (t) => Text(t.className ?? '—')),
              AppColumn(label: 'Date', cell: (t) => Text(_fmt(t.transferDate))),
              AppColumn(
                label: 'Status',
                cell: (t) => StatusBadge.forStatus(
                  t.finalized ? 'active' : 'pending',
                ),
              ),
              AppColumn(
                label: '',
                cell: (t) => t.finalized
                    ? const SizedBox.shrink()
                    : FilledButton(
                        onPressed: () => _finalize(context, ref, t),
                        child: const Text('Add'),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _finalize(
    BuildContext context,
    WidgetRef ref,
    StudentTransfer t,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await ConfirmDialog.show(
      context,
      title: 'Finalise transfer?',
      message: 'Enrol ${t.studentName} from ${t.branchName} as a student.',
      confirmLabel: 'Add',
    );
    if (!ok) return;
    final students = ref.read(studentRepositoryProvider);
    await ref.read(transferRepositoryProvider).finalizeIncoming(t.id, students);
    ref.invalidate(transfersProvider);
    ref.invalidate(studentsProvider);
    messenger.showSnackBar(SnackBar(content: Text('${t.studentName} enrolled.')));
  }

  Future<void> _addIncoming(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    final branch = TextEditingController();
    var date = DateTime.now();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('New Incoming Transfer'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Student Name'),
                ),
                TextField(
                  controller: branch,
                  decoration: const InputDecoration(labelText: 'From Branch'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: Text('Date: ${_fmt(date)}')),
                    TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: date,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) setLocal(() => date = picked);
                      },
                      child: const Text('Pick'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    await ref.read(transferRepositoryProvider).addIncoming(
          studentName: name.text.trim(),
          branchName: branch.text.trim(),
          transferDate: date,
        );
    ref.invalidate(transfersProvider);
    messenger.showSnackBar(const SnackBar(content: Text('Incoming transfer added.')));
  }
}

class TransferredOutPage extends ConsumerWidget {
  const TransferredOutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transfers = ref.watch(transfersProvider);
    return PageScaffold(
      title: 'Transferred (Out)',
      subtitle: 'Students transferred to other branches (read-only log).',
      child: AsyncView<List<StudentTransfer>>(
        value: transfers,
        refresh: transfersProvider,
        emptyIcon: Icons.logout_rounded,
        emptyTitle: 'No outgoing transfers',
        builder: (all) {
          final rows = all
              .where((t) => t.direction == TransferDirection.outbound)
              .toList();
          if (rows.isEmpty) {
            return const EmptyState(
              icon: Icons.logout_rounded,
              title: 'No outgoing transfers',
            );
          }
          return AppDataTable<StudentTransfer>(
            rows: rows,
            columns: [
              AppColumn(label: 'Student', cell: (t) => Text(t.studentName)),
              AppColumn(label: 'To Branch', cell: (t) => Text(t.branchName)),
              AppColumn(label: 'Class', cell: (t) => Text(t.className ?? '—')),
              AppColumn(label: 'Date', cell: (t) => Text(_fmt(t.transferDate))),
            ],
          );
        },
      ),
    );
  }
}
