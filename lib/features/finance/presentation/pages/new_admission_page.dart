/// New Admission — the finance work queue of newly admitted students still
/// needing a per-student fee plan (audit §B.4 "New Admission"). Each row opens
/// the student-plan dialog pre-targeted at that student.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/finance_refs.dart';
import '../controllers/fee_plan_controllers.dart';
import '../widgets/fee_plan_dialogs.dart';

class NewAdmissionPage extends ConsumerWidget {
  const NewAdmissionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final students = ref.watch(studentsWithoutPlanProvider);
    return PageScaffold(
      title: 'New Admission',
      subtitle: 'Newly admitted students that still need a fee plan.',
      child: AsyncView<List<StudentRef>>(
        value: students,
        refresh: studentsWithoutPlanProvider,
        emptyIcon: Icons.check_circle_outline_rounded,
        emptyTitle: 'Every student has a fee plan',
        emptyMessage:
            'Newly admitted students will appear here until they are configured.',
        builder: (list) => AppDataTable<StudentRef>(
          rows: list,
          initialSortColumn: 0,
          columns: [
            AppColumn(
              label: 'Student',
              cell: (s) => Text(s.name),
              sortBy: (s) => s.name,
            ),
            AppColumn(
              label: 'Class',
              cell: (s) => Text(s.className),
              sortBy: (s) => s.className,
            ),
            AppColumn(
              label: '',
              cell: (s) => FilledButton.tonalIcon(
                onPressed: () => showStudentPlanDialog(context, forStudent: s),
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
