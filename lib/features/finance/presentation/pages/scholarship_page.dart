/// Scholarship screen — award scholarships and see every award (audit §B.4
/// step 1). Approval happens on the Scholarships Given queue.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/scholarship.dart';
import '../controllers/scholarship_controller.dart';
import '../finance_format.dart';
import '../widgets/scholarship_dialog.dart';

class ScholarshipPage extends ConsumerWidget {
  const ScholarshipPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scholarships = ref.watch(scholarshipControllerProvider);
    return PageScaffold(
      title: 'Scholarships',
      subtitle: 'Award and track student scholarships.',
      action: FilledButton.icon(
        onPressed: () => showAwardScholarshipDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Award Scholarship'),
      ),
      child: AsyncView<List<Scholarship>>(
        value: scholarships,
        refresh: scholarshipControllerProvider,
        emptyIcon: Icons.volunteer_activism_rounded,
        emptyTitle: 'No scholarships yet',
        emptyMessage: 'Award a scholarship to get started.',
        builder: (list) => AppDataTable<Scholarship>(
          rows: list,
          initialSortColumn: 0,
          columns: [
            AppColumn(
              label: 'Student',
              cell: (s) => Text(s.studentName),
              sortBy: (s) => s.studentName,
            ),
            AppColumn(
              label: 'Class',
              cell: (s) => Text(s.className),
              sortBy: (s) => s.className,
            ),
            AppColumn(label: 'Type', cell: (s) => Text(s.type.label)),
            AppColumn(label: 'Applies To', cell: (s) => Text(s.scope.label)),
            AppColumn(
              label: 'Value',
              numeric: true,
              cell: (s) => Text(scholarshipValueLabel(s)),
            ),
            AppColumn(
              label: 'Status',
              cell: (s) => StatusBadge.forStatus(s.status),
            ),
          ],
        ),
      ),
    );
  }
}

/// The award value rendered as `25%` or `Rs 5,000`.
String scholarshipValueLabel(Scholarship s) =>
    s.isFlatAmount ? formatPkr(s.amount!) : s.percentLabel;
