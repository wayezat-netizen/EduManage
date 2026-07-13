/// Shared curriculum-parameterised exam pages:
///  • [SubjectCatalogPage] — list + add subjects for a curriculum (serves
///    Board's "Board Subjects"/"Add Board Subject" and Cambridge's "Subjects"/
///    "Add Subjects"), one implementation.
///  • [AnnualResultsPage] — a student's aggregate result across all of a
///    curriculum's exams (serves every curriculum's "Annual Result(s)" leaf).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/exam.dart';
import '../../domain/entities/exam_result.dart';
import '../controllers/exam_providers.dart';
import '../exam_format.dart';

class SubjectCatalogPage extends ConsumerWidget {
  const SubjectCatalogPage({super.key, required this.curriculumType});

  final String curriculumType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjects = ref.watch(subjectCatalogProvider(curriculumType));
    return PageScaffold(
      title: '${curriculumLabel(curriculumType)} Subjects',
      subtitle: 'The graded subjects for this curriculum.',
      action: FilledButton.icon(
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Subject'),
      ),
      child: AsyncView<List<ExamSubject>>(
        value: subjects,
        refresh: subjectCatalogProvider(curriculumType),
        emptyIcon: Icons.menu_book_rounded,
        emptyTitle: 'No subjects',
        builder: (list) => AppDataTable<ExamSubject>(
          rows: list,
          columns: [
            AppColumn(label: 'Subject', cell: (s) => Text(s.subjectName)),
            AppColumn(
              label: 'Max Marks',
              numeric: true,
              cell: (s) => Text(formatMarks(s.maxMarks)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    final max = TextEditingController(text: '100');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Subject'),
        content: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Subject Name'),
              ),
              TextField(
                controller: max,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Max Marks'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
        ],
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    await ref.read(subjectCatalogRepositoryProvider).addSubject(
          curriculumType: curriculumType,
          name: name.text.trim(),
          maxMarks: double.tryParse(max.text.trim()) ?? 100,
        );
    ref.invalidate(subjectCatalogProvider(curriculumType));
  }
}

/// Aggregate annual result for one curriculum: averages each student's
/// percentage across every exam in the curriculum.
final _annualProvider = FutureProvider.family<List<_AnnualRow>, String>(
  (ref, curriculum) async {
    final examsRes =
        await ref.watch(examRepositoryProvider).fetchExams(curriculum);
    final exams = examsRes.getOrElse((f) => throw f);
    final byStudent = <String, ({String name, double sum, int n})>{};
    for (final exam in exams) {
      final results = await ref.watch(examResultsProvider(exam).future);
      for (final r in results) {
        final prev = byStudent[r.studentId];
        byStudent[r.studentId] = (
          name: r.studentName,
          sum: (prev?.sum ?? 0) + r.percentage,
          n: (prev?.n ?? 0) + 1,
        );
      }
    }
    final rows = [
      for (final e in byStudent.entries)
        _AnnualRow(
          studentName: e.value.name,
          examCount: e.value.n,
          averagePercent: e.value.n == 0 ? 0 : e.value.sum / e.value.n,
        ),
    ]..sort((a, b) => b.averagePercent.compareTo(a.averagePercent));
    return rows;
  },
);

class _AnnualRow {
  const _AnnualRow({
    required this.studentName,
    required this.examCount,
    required this.averagePercent,
  });
  final String studentName;
  final int examCount;
  final double averagePercent;
}

class AnnualResultsPage extends ConsumerWidget {
  const AnnualResultsPage({super.key, required this.curriculumType});

  final String curriculumType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(_annualProvider(curriculumType));
    return PageScaffold(
      title: '${curriculumLabel(curriculumType)} Annual Result',
      subtitle: 'Aggregated result across all of the year\'s exams.',
      child: AsyncView<List<_AnnualRow>>(
        value: rows,
        refresh: _annualProvider(curriculumType),
        emptyIcon: Icons.emoji_events_rounded,
        emptyTitle: 'No results yet',
        builder: (list) => AppDataTable<_AnnualRow>(
          rows: list,
          columns: [
            AppColumn(label: 'Student', cell: (r) => Text(r.studentName)),
            AppColumn(label: 'Exams', numeric: true, cell: (r) => Text('${r.examCount}')),
            AppColumn(
              label: 'Average %',
              numeric: true,
              cell: (r) => Text(formatPercent(r.averagePercent)),
              sortBy: (r) => r.averagePercent,
            ),
            AppColumn(
              label: 'Grade',
              cell: (r) => StatusBadge.forStatus(gradeFor(r.averagePercent)),
            ),
          ],
        ),
      ),
    );
  }
}
