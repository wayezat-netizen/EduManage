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
    if (context.mounted) AppSnackbar.success(context, '${t.studentName} enrolled.');
  }

  Future<void> _addIncoming(BuildContext context, WidgetRef ref) async {
    await AppFormDialog.show(
      context,
      title: 'New Incoming Transfer',
      fields: const [
        TextSpec('name', 'Student Name', required: true),
        TextSpec('branch', 'From Branch'),
        DateSpec('date', 'Date'),
      ],
      initialValues: {
        'name': '',
        'branch': '',
        'date': DateTime.now(),
      },
      submitLabel: 'Add',
      successMessage: 'Incoming transfer added.',
      onSubmit: (values) async {
        await ref.read(transferRepositoryProvider).addIncoming(
              studentName: (values['name'] as String).trim(),
              branchName: (values['branch'] as String).trim(),
              transferDate: values['date'] as DateTime,
            );
        ref.invalidate(transfersProvider);
      },
    );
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
