/// Student Fee Plan screen — per-student override plans (audit §B.4, tier 2).
/// Same fee categories as the class plan minus Increase-in-Fee%, plus a
/// No. of Installments field. Renders loading / empty / error states.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/fee_plan.dart';
import '../controllers/fee_plan_controllers.dart';
import '../finance_format.dart';
import '../widgets/fee_plan_dialogs.dart';

class StudentFeePlanPage extends ConsumerWidget {
  const StudentFeePlanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(studentFeePlanControllerProvider);
    return PageScaffold(
      title: 'Student Fee Plans',
      subtitle: 'Per-student fee overrides and installment schedules.',
      action: FilledButton.icon(
        onPressed: () => showStudentPlanDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Student Plan'),
      ),
      child: AsyncView<List<FeePlan>>(
        value: plans,
        refresh: studentFeePlanControllerProvider,
        emptyIcon: Icons.person_rounded,
        emptyTitle: 'No student plans yet',
        emptyMessage: 'Create a per-student fee plan to get started.',
        builder: (list) => _StudentPlanTable(plans: list),
      ),
    );
  }
}

class _StudentPlanTable extends ConsumerWidget {
  const _StudentPlanTable({required this.plans});

  final List<FeePlan> plans;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppDataTable<FeePlan>(
      rows: plans,
      initialSortColumn: 0,
      columns: [
        AppColumn(
          label: 'Student',
          cell: (p) => Text(p.studentName ?? '—'),
          sortBy: (p) => p.studentName ?? '',
        ),
        AppColumn(
          label: 'Class',
          cell: (p) => Text(p.className),
          sortBy: (p) => p.className,
        ),
        AppColumn(
          label: 'Base Total',
          numeric: true,
          cell: (p) => Text(formatPkr(p.baseTotal)),
          sortBy: (p) => p.baseTotal,
        ),
        AppColumn(
          label: 'Late Fee',
          numeric: true,
          cell: (p) => Text(formatPkr(p.lateFee)),
        ),
        AppColumn(
          label: 'Installments',
          cell: (p) => Text(p.installments?.toString() ?? '—'),
        ),
        AppColumn(
          label: '',
          cell: (p) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined, size: 18),
                onPressed: () => showStudentPlanDialog(context, existing: p),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                onPressed: () => _confirmDelete(context, ref, p),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    FeePlan plan,
  ) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Delete student plan?',
      message:
          'The fee plan for ${plan.studentName ?? 'this student'} will be removed. This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    await ref.read(studentFeePlanControllerProvider.notifier).delete(plan.id);
  }
}
