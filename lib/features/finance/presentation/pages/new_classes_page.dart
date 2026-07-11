/// List of New Classes — the finance work queue of classes that still need a
/// class-level fee plan (audit §B.4 "List of New Classes"). Each row opens the
/// class-plan dialog pre-targeted at that class. Empties out once every class
/// is configured.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/finance_refs.dart';
import '../controllers/fee_plan_controllers.dart';
import '../widgets/fee_plan_dialogs.dart';

class NewClassesPage extends ConsumerWidget {
  const NewClassesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classes = ref.watch(classesWithoutPlanProvider);
    return PageScaffold(
      title: 'List of New Classes',
      subtitle: 'Classes that still need a fee plan.',
      child: AsyncView<List<ClassRef>>(
        value: classes,
        refresh: classesWithoutPlanProvider,
        emptyIcon: Icons.check_circle_outline_rounded,
        emptyTitle: 'All classes have a fee plan',
        emptyMessage: 'New classes will appear here until they are configured.',
        builder: (list) => AppDataTable<ClassRef>(
          rows: list,
          initialSortColumn: 0,
          columns: [
            AppColumn(
              label: 'Class',
              cell: (c) => Text(c.name),
              sortBy: (c) => c.name,
            ),
            AppColumn(
              label: '',
              cell: (c) => FilledButton.tonalIcon(
                onPressed: () => showClassPlanDialog(context, forClass: c),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Create Plan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
