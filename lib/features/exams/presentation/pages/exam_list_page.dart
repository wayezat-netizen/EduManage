/// Examination screen for one curriculum (Junior / Middle / Board / Cambridge).
/// Lists the exams available for that curriculum's classes.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/exam.dart';
import '../controllers/exam_list_controller.dart';
import '../controllers/exam_providers.dart';
import '../exam_format.dart';

class ExamListPage extends ConsumerWidget {
  const ExamListPage({super.key, required this.curriculumType});

  final String curriculumType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exams = ref.watch(examListControllerProvider(curriculumType));
    final label = curriculumLabel(curriculumType);
    return PageScaffold(
      title: '$label Examination',
      subtitle: 'Available exams for every $label class.',
      child: AsyncView<List<Exam>>(
        value: exams,
        refresh: examListControllerProvider(curriculumType),
        emptyIcon: Icons.assignment_rounded,
        emptyTitle: 'No exams yet',
        emptyMessage:
            'No exams are available yet. Ask an administrator to add the class subjects and exam records.',
        builder: (list) => AppDataTable<Exam>(
          rows: list,
          initialSortColumn: 0,
          columns: [
            AppColumn(
              label: 'Class',
              cell: (e) => NameCell(
                e.className,
                subtitle: e.name,
                icon: Icons.class_rounded,
              ),
              sortBy: (e) => e.className,
            ),
            AppColumn(
              label: 'Term',
              cell: (e) => TagCell(e.termName),
              sortBy: (e) => e.termName,
            ),
            AppColumn(
              label: 'Subjects',
              numeric: true,
              cell: (e) => CountCell(e.subjects.length),
            ),
            AppColumn(
              label: 'Status',
              cell: (e) => StatusBadge(
                e.locked ? 'Locked' : 'Open',
                tone: e.locked ? BadgeTone.neutral : BadgeTone.info,
              ),
            ),
          ],
        ),
      ),
    );
  }

}
