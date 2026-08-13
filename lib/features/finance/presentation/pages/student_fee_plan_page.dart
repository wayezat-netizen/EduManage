/// Student Fee Plan screen — per-student override plans (audit §B.4, tier 2).
/// Same fee categories as the class plan minus Increase-in-Fee%, plus a
/// No. of Installments field. Renders loading / empty / error states.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/fee_plan.dart';
import '../controllers/fee_plan_controllers.dart';
import '../controllers/finance_providers.dart';
import '../widgets/fee_plan_forms.dart';

class StudentFeePlanPage extends ConsumerWidget {
  const StudentFeePlanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(studentFeePlansStreamProvider);
    return PageScaffold(
      title: 'Student Fee Plans',
      subtitle: 'Per-student fee overrides and installment schedules.',
      icon: Icons.person_rounded,
      action: AppButton(
        label: 'New Student Plan',
        icon: Icons.add_rounded,
        onPressed: () => showStudentPlanForm(context),
      ),
      child: AsyncView<List<FeePlan>>(
        value: plans,
        refresh: studentFeePlansStreamProvider,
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
      itemLabel: 'student plans',
      emptyIcon: Icons.person_rounded,
      emptyTitle: 'No student plans yet',
      columns: [
        AppColumn(
          label: 'Student',
          cell: (p) => NameCell(p.studentName ?? '—'),
          sortBy: (p) => p.studentName ?? '',
        ),
        AppColumn(
          label: 'Class',
          cell: (p) => TagCell(p.className),
          sortBy: (p) => p.className,
        ),
        AppColumn(
          label: 'Base Total',
          numeric: true,
          cell: (p) => MoneyCell(p.baseTotal, strong: true),
          sortBy: (p) => p.baseTotal,
        ),
        AppColumn(
          label: 'Late Fee',
          numeric: true,
          cell: (p) => MoneyCell(p.lateFee, dashWhenZero: true),
        ),
        AppColumn(
          label: 'Installments',
          cell: (p) => ValueCell(p.installments?.toString()),
        ),
        AppColumn(
          label: '',
          cell: (p) => RowActions([
            RowAction(
              icon: Icons.edit_outlined,
              tooltip: 'Edit',
              onPressed: () => showStudentPlanForm(context, existing: p),
            ),
            RowAction(
              icon: Icons.delete_outline_rounded,
              tooltip: 'Delete',
              danger: true,
              onPressed: () => _confirmDelete(context, ref, p),
            ),
          ]),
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
