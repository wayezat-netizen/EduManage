/// Admission — Stage 2 of the pipeline (audit §B.2). Lists registrations by
/// status with the queue actions: Registration Payment (opens a printable
/// challan preview), Approve (creates the Student), Reject, Reconsider; rejected
/// rows offer Re-Open. Every state change is POST-style behind a ConfirmDialog
/// (audit Part E #3 — never a bare GET link).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
              final rows = all.where((r) => r.status == _filter).toList();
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
          cell: (r) => NameCell(
            '${r.firstName} ${r.lastName}',
            subtitle: r.id.toUpperCase(),
            icon: Icons.person_rounded,
          ),
          sortBy: (r) => r.firstName,
        ),
        AppColumn(label: 'Class', cell: (r) => TagCell(r.className ?? '')),
        AppColumn(label: 'Section', cell: (r) => ValueCell(r.sectionName)),
        AppColumn(label: 'Test Date', cell: (r) => DateCell(r.entryTestDate)),
        if (status == RegistrationStatus.rejected)
          AppColumn(
            label: 'Reason',
            cell: (r) => ValueCell(r.rejectionReason, maxWidth: 240),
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
    // Five labelled buttons made this the widest column on the page by a wide
    // margin. Only the decision that moves the row forward keeps its label —
    // the rest become the shared 32px icon actions, as on the challan table.
    final rejected = status == RegistrationStatus.rejected;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (rejected)
          TextButton(
            onPressed: () => _reopen(context, ref),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Re-Open'),
          )
        else
          TextButton(
            onPressed: () =>
                context.push('/admin/admission/process', extra: reg),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Process'),
          ),
        RowActions([
          RowAction(
            icon: Icons.payments_outlined,
            tooltip: 'Registration payment',
            onPressed: () => _payment(context),
          ),
          if (!rejected) ...[
            RowAction(
              icon: Icons.check_circle_outline_rounded,
              tooltip: 'Approve admission',
              onPressed: () => _approve(context, ref),
            ),
            RowAction(
              icon: Icons.history_rounded,
              tooltip: 'Reconsider',
              onPressed: () => _reconsider(context, ref),
            ),
            RowAction(
              icon: Icons.cancel_outlined,
              tooltip: 'Reject',
              danger: true,
              onPressed: () => _reject(context, ref),
            ),
          ],
        ]),
      ],
    );
  }

  String get _name => '${reg.firstName} ${reg.lastName}';

  Future<void> _approve(BuildContext context, WidgetRef ref) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Approve admission?',
      message: 'Approving $_name will create their student record.',
      confirmLabel: 'Approve',
    );
    if (!ok) return;
    try {
      final students = ref.read(studentRepositoryProvider);
      await ref.read(registrationRepositoryProvider).approve(reg.id, students);
    } catch (e) {
      // A refused write (RLS, schema drift) used to escape into the framework
      // and leave the queue looking as though nothing had happened.
      if (context.mounted) AppSnackbar.error(context, 'Approval failed: $e');
      return;
    }
    ref.invalidate(registrationsProvider);
    ref.invalidate(studentsProvider);
    if (context.mounted) AppSnackbar.success(context, '$_name admitted.');
  }

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    await AppFormDialog.show(
      context,
      title: 'Reject $_name?',
      fields: const [TextSpec('reason', 'Reason (optional)')],
      initialValues: const {'reason': ''},
      submitLabel: 'Reject',
      successMessage: '$_name rejected.',
      onSubmit: (values) async {
        await ref
            .read(registrationRepositoryProvider)
            .reject(reg.id, reason: values['reason'] as String);
        ref.invalidate(registrationsProvider);
      },
    );
  }

  Future<void> _reconsider(BuildContext context, WidgetRef ref) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Reconsider?',
      message: 'Move $_name to the Reconsider list.',
      confirmLabel: 'Reconsider',
    );
    if (!ok) return;
    try {
      await ref.read(registrationRepositoryProvider).reconsider(reg.id);
    } catch (e) {
      if (context.mounted) AppSnackbar.error(context, 'Could not move: $e');
      return;
    }
    ref.invalidate(registrationsProvider);
    if (context.mounted) {
      AppSnackbar.success(context, '$_name moved to reconsider.');
    }
  }

  Future<void> _reopen(BuildContext context, WidgetRef ref) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Re-Open?',
      message: 'Return $_name to the pending Admission queue.',
      confirmLabel: 'Re-Open',
    );
    if (!ok) return;
    try {
      await ref.read(registrationRepositoryProvider).reopen(reg.id);
    } catch (e) {
      if (context.mounted) AppSnackbar.error(context, 'Could not re-open: $e');
      return;
    }
    ref.invalidate(registrationsProvider);
    if (context.mounted) AppSnackbar.success(context, '$_name re-opened.');
  }

  /// Registration Payment — a printable 3-copy challan preview (audit §B.2).
  /// Real print/PDF is Phase 2; this shows the functional slip.
  Future<void> _payment(BuildContext context) async {
    final t = Theme.of(context).extension<AppTokens>()!;
    await AppDialog.show<void>(
      context,
      title: 'Registration Fee — Payment Challan',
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
              Text(
                'Applicant: $_name',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text('Reg #: ${reg.id.toUpperCase()}'),
              Text('Class: ${reg.className ?? '—'}'),
              const Divider(height: 20),
              const Text('Registration Fee'),
              const SizedBox(height: 8),
              Text(
                'School Copy · Bank Copy · Student Copy',
                style: TextStyle(fontSize: 11, color: t.gray),
              ),
            ],
          ),
        ),
      ),
      actions: [
        AppButton(
          label: 'Close',
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
