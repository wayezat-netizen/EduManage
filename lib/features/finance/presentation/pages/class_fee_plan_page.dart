/// Class Fee Plan screen — the per-class default fee plans (audit §B.4, tier 1).
/// Lists configured class plans and lets you create/edit/delete one. Renders
/// loading / empty / error states (screen DoD).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/fee_plan.dart';
import '../controllers/fee_plan_controllers.dart';
import '../finance_format.dart';
import '../widgets/fee_plan_dialogs.dart';

class ClassFeePlanPage extends ConsumerWidget {
  const ClassFeePlanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(classFeePlanControllerProvider);
    return PageScaffold(
      title: 'Class Fee Plans',
      subtitle: 'Default fee schedules applied per class.',
      action: FilledButton.icon(
        onPressed: () => showClassPlanDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Class Plan'),
      ),
      child: AsyncView<List<FeePlan>>(
        value: plans,
        refresh: classFeePlanControllerProvider,
        emptyIcon: Icons.request_quote_rounded,
        emptyTitle: 'No class plans yet',
        emptyMessage: 'Create a class fee plan to get started.',
        builder: (list) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppCard(
              padding: EdgeInsets.all(14),
              child: Text(
                'You can select a class here, or configure a specific student from New Admission / Student Fee Plan.',
              ),
            ),
            const SizedBox(height: 16),
            _ClassPlanTable(plans: list),
          ],
        ),
      ),
    );
  }
}

class _ClassPlanTable extends ConsumerWidget {
  const _ClassPlanTable({required this.plans});

  final List<FeePlan> plans;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppDataTable<FeePlan>(
      rows: plans,
      initialSortColumn: 0,
      columns: [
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
          label: 'Increase %',
          cell: (p) => Text(
            p.increaseFeePercent == null
                ? '—'
                : '${p.increaseFeePercent!.toStringAsFixed(0)}%',
          ),
        ),
        AppColumn(
          label: '',
          cell: (p) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined, size: 18),
                onPressed: () => showClassPlanDialog(context, existing: p),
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
      title: 'Delete class plan?',
      message:
          'The fee plan for ${plan.className} will be removed. This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    await ref.read(classFeePlanControllerProvider.notifier).delete(plan.id);
  }
}
