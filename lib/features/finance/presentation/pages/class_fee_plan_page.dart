/// Class Fee Plan screen — the per-class default fee plans (audit §B.4, tier 1).
/// Lists configured class plans and lets you create/edit/delete one. Renders
/// loading / empty / error states (screen DoD).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/fee_plan.dart';
import '../controllers/fee_plan_controllers.dart';
import '../controllers/finance_providers.dart';
import '../widgets/fee_plan_forms.dart';

class ClassFeePlanPage extends ConsumerWidget {
  const ClassFeePlanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(classFeePlansStreamProvider);
    return PageScaffold(
      title: 'Class Fee Plans',
      subtitle: 'Default fee schedules applied per class.',
      icon: Icons.groups_rounded,
      action: AppButton(
        label: 'New Class Plan',
        icon: Icons.add_rounded,
        onPressed: () => showClassPlanForm(context),
      ),
      child: AsyncView<List<FeePlan>>(
        value: plans,
        refresh: classFeePlansStreamProvider,
        emptyIcon: Icons.request_quote_rounded,
        emptyTitle: 'No class plans yet',
        emptyMessage: 'Create a class fee plan to get started.',
        builder: (list) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _PlanScopeHint(),
            const SizedBox(height: 16),
            _ClassPlanTable(plans: list),
          ],
        ),
      ),
    );
  }
}

/// The "where does this apply" note. Was a bare sentence in a card; now it
/// reads as an information callout, in the same tinted-glyph shape the rest of
/// the module uses for guidance.
class _PlanScopeHint extends StatelessWidget {
  const _PlanScopeHint();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 16, 13),
      decoration: BoxDecoration(
        color: t.blueLt,
        borderRadius: BorderRadius.circular(t.radius),
        border: Border.all(color: t.royal.withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline_rounded, size: 18, color: t.royal),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              'You can select a class here, or configure a specific student '
              'from New Admission / Student Fee Plan.',
              style: TextStyle(fontSize: 12.5, color: t.text, height: 1.4),
            ),
          ),
        ],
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
      itemLabel: 'class plans',
      emptyIcon: Icons.request_quote_rounded,
      emptyTitle: 'No class plans yet',
      columns: [
        AppColumn(
          label: 'Class',
          cell: (p) => NameCell(p.className),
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
          label: 'Increase %',
          cell: (p) => p.increaseFeePercent == null
              ? const ValueCell(null)
              : TagCell('${p.increaseFeePercent!.toStringAsFixed(0)}%'),
        ),
        AppColumn(
          label: '',
          cell: (p) => RowActions([
            RowAction(
              icon: Icons.edit_outlined,
              tooltip: 'Edit',
              onPressed: () => showClassPlanForm(context, existing: p),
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
