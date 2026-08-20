/// Transferred (IN) and Transferred (OUT) views (audit §B.2). IN lists incoming
/// transfers with an "Add" action that finalises them into a student; OUT is a
/// read-only log of students transferred to other branches.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/student.dart';
import '../../domain/entities/student_transfer.dart';
import '../controllers/student_providers.dart';
import '../widgets/student_detail_dialog.dart';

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
                cell: (t) =>
                    StatusBadge.forStatus(t.finalized ? 'active' : 'pending'),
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
    try {
      final students = ref.read(studentRepositoryProvider);
      await ref
          .read(transferRepositoryProvider)
          .finalizeIncoming(t.id, students);
    } catch (e) {
      if (context.mounted) AppSnackbar.error(context, 'Could not enrol: $e');
      return;
    }
    ref.invalidate(transfersProvider);
    ref.invalidate(studentsProvider);
    if (context.mounted) {
      AppSnackbar.success(context, '${t.studentName} enrolled.');
    }
  }

  Future<void> _addIncoming(BuildContext context, WidgetRef ref) async {
    await AppFormPage.push(
      context,
      title: 'New Incoming Transfer',
      fields: const [
        TextSpec('name', 'Student Name', required: true),
        TextSpec('branch', 'From Branch'),
        DateSpec('date', 'Date'),
      ],
      initialValues: {'name': '', 'branch': '', 'date': DateTime.now()},
      submitLabel: 'Add',
      successMessage: 'Incoming transfer added.',
      onSubmit: (values) async {
        await ref
            .read(transferRepositoryProvider)
            .addIncoming(
              studentName: (values['name'] as String).trim(),
              branchName: (values['branch'] as String).trim(),
              transferDate: values['date'] as DateTime,
            );
        ref.invalidate(transfersProvider);
      },
    );
  }
}

class TransferredOutPage extends ConsumerStatefulWidget {
  const TransferredOutPage({super.key});

  @override
  ConsumerState<TransferredOutPage> createState() => _TransferredOutPageState();
}

class _TransferredOutPageState extends ConsumerState<TransferredOutPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _viewProfile(StudentTransfer t) async {
    final List<Student> students;
    try {
      students = await ref.read(studentRepositoryProvider).getStudents();
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'Could not load the roster: $e');
      return;
    }
    final match = students.cast<Student?>().firstWhere(
      (s) => s?.id == t.studentId || s?.fullName == t.studentName,
      orElse: () => null,
    );
    if (!mounted) return;
    // Outgoing transfers can predate the current roster (or belong to another
    // branch), so always provide a read-only record instead of a dead-end.
    await showStudentDetail(
      context,
      match ??
          Student(
            id: t.studentId ?? t.id,
            fullName: t.studentName,
            rollNumber: t.studentId,
            className: t.className,
            status: 'transferred',
          ),
    );
  }

  Future<void> _addOutgoing() async {
    final students = await ref.read(studentsProvider.future);
    if (!mounted) return;
    final active = students.where((s) => s.status == 'active').toList()
      ..sort((a, b) => a.fullName.compareTo(b.fullName));
    if (active.isEmpty) {
      AppSnackbar.error(context, 'There are no active students to transfer.');
      return;
    }

    await AppFormPage.push(
      context,
      title: 'Transfer Student Out',
      subtitle: 'Record the destination and date for the student transfer.',
      fields: [
        DropdownSpec(
          'studentId',
          'Student',
          required: true,
          items: [
            for (final student in active)
              (student.id, '${student.fullName} (${student.rollNumber ?? student.id})'),
          ],
        ),
        const TextSpec(
          'branch',
          'Destination Branch',
          required: true,
          hintText: 'e.g. North Campus',
        ),
        const DateSpec('date', 'Transfer Date'),
        const TextSpec('notes', 'Notes', maxLines: 3),
      ],
      initialValues: {'studentId': active.first.id, 'branch': '', 'date': DateTime.now(), 'notes': ''},
      submitLabel: 'Record Transfer',
      successMessage: 'Outgoing transfer recorded.',
      onSubmit: (values) async {
        final student = active.firstWhere((s) => s.id == values['studentId']);
        await ref.read(transferRepositoryProvider).transferOut(
              studentId: student.id,
              studentName: student.fullName,
              className: student.className,
              branchName: (values['branch'] as String).trim(),
              transferDate: values['date'] as DateTime,
              notes: (values['notes'] as String).trim().isEmpty
                  ? null
                  : (values['notes'] as String).trim(),
            );
        ref.invalidate(transfersProvider);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final transfers = ref.watch(transfersProvider);
    return PageScaffold(
      title: 'Transferred (Out)',
      subtitle: 'Students transferred to other branches. Search and view profile.',
      action: FilledButton.icon(
        onPressed: _addOutgoing,
        icon: const Icon(Icons.logout_rounded),
        label: const Text('Transfer Student'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 360,
            child: AppTextField(
              label: 'Search by roll number or student name',
              controller: _search,
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            ),
          ),
          const SizedBox(height: 16),
          AsyncView<List<StudentTransfer>>(
            value: transfers,
            refresh: transfersProvider,
            emptyIcon: Icons.logout_rounded,
            emptyTitle: 'No outgoing transfers',
            builder: (all) {
              final rows = all
                  .where((t) => t.direction == TransferDirection.outbound)
                  .where(
                    (t) =>
                        _query.isEmpty ||
                        t.studentName.toLowerCase().contains(_query) ||
                        (t.studentId ?? '').toLowerCase().contains(_query),
                  )
                  .toList();
              if (rows.isEmpty) {
                return const EmptyState(
                  icon: Icons.logout_rounded,
                  title: 'No matching outgoing transfers',
                );
              }
              return AppDataTable<StudentTransfer>(
                rows: rows,
                columns: [
                  AppColumn(label: 'Student', cell: (t) => Text(t.studentName)),
                  AppColumn(
                    label: 'Roll / ID',
                    cell: (t) => Text(t.studentId ?? '—'),
                  ),
                  AppColumn(label: 'To Branch', cell: (t) => Text(t.branchName)),
                  AppColumn(
                    label: 'Class',
                    cell: (t) => Text(t.className ?? '—'),
                  ),
                  AppColumn(
                    label: 'Transfer Date',
                    cell: (t) => Text(_fmt(t.transferDate)),
                  ),
                  AppColumn(
                    label: 'Status',
                    cell: (_) => StatusBadge.forStatus('transferred'),
                  ),
                  AppColumn(
                    label: '',
                    cell: (t) => TextButton.icon(
                      onPressed: () => _viewProfile(t),
                      icon: const Icon(Icons.person_search_rounded, size: 18),
                      label: const Text('View Profile'),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
