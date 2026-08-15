/// Results — pick an exam in the curriculum and view the class result sheet:
/// each student's subject marks, total, percentage, grade and pass/fail.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/exam.dart';
import '../../domain/entities/exam_result.dart';
import '../controllers/exam_list_controller.dart';
import '../controllers/exam_providers.dart';
import '../exam_format.dart';
import '../widgets/exam_cells.dart';
import 'report_card_page.dart';

class ResultsPage extends ConsumerStatefulWidget {
  const ResultsPage({super.key, required this.curriculumType});

  final String curriculumType;

  @override
  ConsumerState<ResultsPage> createState() => _ResultsPageState();
}

class _ResultsPageState extends ConsumerState<ResultsPage> {
  Exam? _exam;

  @override
  Widget build(BuildContext context) {
    final label = curriculumLabel(widget.curriculumType);
    final exams = ref.watch(examListControllerProvider(widget.curriculumType));

    return PageScaffold(
      title: '$label Results',
      subtitle: 'Class result sheets with totals, grades and pass/fail.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCard(
            // AppDropdownField already renders the loading/error states for an
            // AsyncValue, so the picker matches every other filter in the app
            // instead of flashing a bare progress bar inside the card.
            child: SizedBox(
              width: 280,
              child: AppDropdownField<Exam>(
                label: 'Exam',
                value: _exam,
                itemsAsync: exams.whenData(
                  (list) => [
                    for (final e in list) (e, '${e.className} · ${e.termName}'),
                  ],
                ),
                onChanged: (e) => setState(() => _exam = e),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (_exam == null)
            const EmptyState(
              icon: Icons.grade_rounded,
              title: 'Select an exam',
              message: 'Choose an exam to see its class result sheet.',
            )
          else
            _ResultsTable(exam: _exam!),
        ],
      ),
    );
  }
}

class _ResultsTable extends ConsumerWidget {
  const _ResultsTable({required this.exam});

  final Exam exam;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(examResultsProvider(exam));
    return AsyncView<List<StudentExamResult>>(
      value: results,
      refresh: examResultsProvider(exam),
      emptyIcon: Icons.grade_rounded,
      emptyTitle: 'No marks recorded',
      emptyMessage: 'Enter marks for this exam to see results.',
      builder: (rows) => AppDataTable<StudentExamResult>(
        rows: rows,
        initialSortColumn: 0,
        columns: [
          AppColumn(
            label: 'Student',
            cell: (r) => NameCell(r.studentName, icon: Icons.person_rounded),
            sortBy: (r) => r.studentName,
          ),
          for (var i = 0; i < exam.subjects.length; i++)
            AppColumn(
              label: exam.subjects[i].subjectName,
              numeric: true,
              cell: (r) =>
                  MarksCell(r.scores[i].obtained, r.scores[i].maxMarks, curriculumType: r.curriculumType),
            ),
          AppColumn(
            label: 'Total',
            numeric: true,
            cell: (r) => MarksCell(r.obtainedTotal, r.maxTotal, strong: true, curriculumType: r.curriculumType),
            sortBy: (r) => r.obtainedTotal,
          ),
          AppColumn(
            label: '%',
            numeric: true,
            cell: (r) => RateCell.percent(r.percentage),
            sortBy: (r) => r.percentage,
          ),
          AppColumn(label: 'Grade', cell: (r) => GradeCell(r.grade)),
          AppColumn(
            label: 'Result',
            cell: (r) => StatusBadge(
              r.passed ? 'PASS' : 'FAIL',
              tone: r.passed ? BadgeTone.success : BadgeTone.danger,
            ),
          ),
          AppColumn(
            label: '',
            // The full-width text button made the last column as wide as the
            // subject columns; every other table in the app ends in the same
            // compact icon action.
            cell: (r) => RowActions([
              RowAction(
                icon: Icons.visibility_rounded,
                tooltip: 'View result',
                onPressed: () => context.push(
                  '/admin/report-card/view',
                  extra: ReportCardRouteData(exam: exam, result: r),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}
