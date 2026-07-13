/// Admission — Stage 2 of the pipeline (audit §B.2). Lists registrations by
/// status with the queue actions: Registration Payment (opens a printable
/// challan preview), Approve (creates the Student), Reject, Reconsider; rejected
/// rows offer Re-Open. Every state change is POST-style behind a ConfirmDialog
/// (audit Part E #3 — never a bare GET link).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/registration.dart';
import '../controllers/student_providers.dart';

class AdmissionQueuePage extends ConsumerStatefulWidget {
  const AdmissionQueuePage({super.key});

  @override
  ConsumerState<AdmissionQueuePage> createState() => _AdmissionQueuePageState();
}

class _AdmissionQueuePageState extends ConsumerState<AdmissionQueuePage> {
  String _filter = RegistrationStatus.pending;

  static const _filters = [
    (RegistrationStatus.pending, 'Pending'),
    (RegistrationStatus.reconsider, 'Reconsider'),
    (RegistrationStatus.approved, 'Approved'),
    (RegistrationStatus.rejected, 'Rejected'),
  ];

  @override
  Widget build(BuildContext context) {
    final registrations = ref.watch(registrationsProvider);
    return PageScaffold(
      title: 'Admission',
      subtitle: 'Approve, reject or reconsider registered applicants.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final (value, label) in _filters)
                ChoiceChip(
                  label: Text(label),
                  selected: _filter == value,
                  onSelected: (_) => setState(() => _filter = value),
                ),
            ],
          ),
          const SizedBox(height: 16),
          AsyncView<List<Registration>>(
            value: registrations,
            refresh: registrationsProvider,
            emptyIcon: Icons.how_to_reg_outlined,
            emptyTitle: 'No registrations',
            builder: (all) {
              final rows =
                  all.where((r) => r.status == _filter).toList();
              if (rows.isEmpty) {
                return const EmptyState(
                  icon: Icons.inbox_rounded,
                  title: 'Nothing in this queue',
                );
              }
              return _QueueTable(rows: rows, status: _filter);
            },
          ),
        ],
      ),
    );
  }
}

class _QueueTable extends ConsumerWidget {
  const _QueueTable({required this.rows, required this.status});

  final List<Registration> rows;
  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppDataTable<Registration>(
      rows: rows,
      initialSortColumn: 0,
      columns: [
        AppColumn(
          label: 'Name',
          cell: (r) => Text('${r.firstName} ${r.lastName}'),
          sortBy: (r) => r.firstName,
        ),
        AppColumn(label: 'Reg #', cell: (r) => Text(r.id.toUpperCase())),
        AppColumn(label: 'Class', cell: (r) => Text(r.className ?? '—')),
        AppColumn(label: 'Section', cell: (r) => Text(r.sectionName ?? '—')),
        AppColumn(
          label: 'Test Date',
          cell: (r) => Text(r.entryTestDate == null
              ? '—'
              : '${r.entryTestDate!.day}/${r.entryTestDate!.month}/${r.entryTestDate!.year}'),
        ),
        if (status == RegistrationStatus.rejected)
          AppColumn(
            label: 'Reason',
            cell: (r) => Text(r.rejectionReason ?? '—'),
          ),
        AppColumn(
          label: '',
          cell: (r) => _RowActions(reg: r, status: status),
        ),
      ],
    );
  }
}

class _RowActions extends ConsumerWidget {
  const _RowActions({required this.reg, required this.status});

  final Registration reg;
  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton(
          onPressed: () => _payment(context),
          child: const Text('Registration Payment'),
        ),
        if (status == RegistrationStatus.rejected)
          TextButton(
            onPressed: () => _reopen(context, ref),
            child: const Text('Re-Open'),
          )
        else ...[
          TextButton(
            onPressed: () => _approve(context, ref),
            child: const Text('Approve'),
          ),
          TextButton(
            onPressed: () => _reconsider(context, ref),
            child: const Text('Reconsider'),
          ),
          TextButton(
            onPressed: () => _reject(context, ref),
            child: const Text('Reject'),
          ),
        ],
      ],
    );
  }

  String get _name => '${reg.firstName} ${reg.lastName}';

  Future<void> _approve(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await ConfirmDialog.show(
      context,
      title: 'Approve admission?',
      message: 'Approving $_name will create their student record.',
      confirmLabel: 'Approve',
    );
    if (!ok) return;
    final students = ref.read(studentRepositoryProvider);
    await ref.read(registrationRepositoryProvider).approve(reg.id, students);
    ref.invalidate(registrationsProvider);
    ref.invalidate(studentsProvider);
    messenger.showSnackBar(SnackBar(content: Text('$_name admitted.')));
  }

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reject $_name?'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Reason (optional)'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Reject')),
        ],
      ),
    );
    if (ok != true) return;
    await ref
        .read(registrationRepositoryProvider)
        .reject(reg.id, reason: controller.text.trim());
    ref.invalidate(registrationsProvider);
    messenger.showSnackBar(SnackBar(content: Text('$_name rejected.')));
  }

  Future<void> _reconsider(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await ConfirmDialog.show(
      context,
      title: 'Reconsider?',
      message: 'Move $_name to the Reconsider list.',
      confirmLabel: 'Reconsider',
    );
    if (!ok) return;
    await ref.read(registrationRepositoryProvider).reconsider(reg.id);
    ref.invalidate(registrationsProvider);
    messenger.showSnackBar(SnackBar(content: Text('$_name moved to reconsider.')));
  }

  Future<void> _reopen(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await ConfirmDialog.show(
      context,
      title: 'Re-Open?',
      message: 'Return $_name to the pending Admission queue.',
      confirmLabel: 'Re-Open',
    );
    if (!ok) return;
    await ref.read(registrationRepositoryProvider).reopen(reg.id);
    ref.invalidate(registrationsProvider);
    messenger.showSnackBar(SnackBar(content: Text('$_name re-opened.')));
  }

  /// Registration Payment — a printable 3-copy challan preview (audit §B.2).
  /// Real print/PDF is Phase 2; this shows the functional slip.
  Future<void> _payment(BuildContext context) async {
    final t = Theme.of(context).extension<AppTokens>()!;
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Registration Fee — Payment Challan'),
        content: SizedBox(
          width: 380,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: t.border),
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Applicant: $_name',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text('Reg #: ${reg.id.toUpperCase()}'),
                Text('Class: ${reg.className ?? '—'}'),
                const Divider(height: 20),
                const Text('Registration Fee'),
                const SizedBox(height: 8),
                Text('School Copy · Bank Copy · Student Copy',
                    style: TextStyle(fontSize: 11, color: t.gray)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
