/// Middle pages (audit §B.3): Classes Success Table (per-class pass/fail counts
/// + average %) and Fail Students (students below the pass threshold), both
/// computed from the shared grading logic — no new entity.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/exam_result.dart';
import '../controllers/exam_providers.dart';
import '../exam_format.dart';

/// Per-class pass/fail rollup for all Middle exams.
final _successProvider = FutureProvider<List<_ClassSuccess>>((ref) async {
  final examsRes = await ref
      .watch(examRepositoryProvider)
      .fetchExams(CurriculumType.middle);
  final exams = examsRes.getOrElse((f) => throw f);
  final rows = <_ClassSuccess>[];
  for (final exam in exams) {
    final results = await ref.watch(examResultsProvider(exam).future);
    final entered = results.where((r) => r.scores.any((s) => s.isEntered));
    final passed = entered.where((r) => r.passed).length;
    final total = entered.length;
    final avg = total == 0
        ? 0.0
        : entered.map((r) => r.percentage).reduce((a, b) => a + b) / total;
    rows.add(
      _ClassSuccess(
        className: exam.className,
        examName: exam.name,
        passed: passed,
        failed: total - passed,
        averagePercent: avg,
      ),
    );
  }
  return rows;
});

/// Middle students below the pass threshold, across all Middle exams.
final _failProvider = FutureProvider<List<_FailRow>>((ref) async {
  final examsRes = await ref
      .watch(examRepositoryProvider)
      .fetchExams(CurriculumType.middle);
  final exams = examsRes.getOrElse((f) => throw f);
  final rows = <_FailRow>[];
  for (final exam in exams) {
    final results = await ref.watch(examResultsProvider(exam).future);
    for (final r in results.where(
      (r) => r.scores.any((s) => s.isEntered) && !r.passed,
    )) {
      rows.add(
        _FailRow(
          studentName: r.studentName,
          className: exam.className,
          percentage: r.percentage,
        ),
      );
    }
  }
  return rows..sort((a, b) => a.percentage.compareTo(b.percentage));
});

class _ClassSuccess {
  const _ClassSuccess({
    required this.className,
    required this.examName,
    required this.passed,
    required this.failed,
    required this.averagePercent,
  });
  final String className;
  final String examName;
  final int passed;
  final int failed;
  final double averagePercent;
}

class _FailRow {
  const _FailRow({
    required this.studentName,
    required this.className,
    required this.percentage,
  });
  final String studentName;
  final String className;
  final double percentage;
}

class ClassSuccessTablePage extends ConsumerWidget {
  const ClassSuccessTablePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(_successProvider);
    return PageScaffold(
      title: 'Classes Success Table',
      subtitle:
          'Pass/fail counts and averages per Middle class exam '
          '(pass mark $kPassPercentage%).',
      child: AsyncView<List<_ClassSuccess>>(
        value: rows,
        refresh: _successProvider,
        emptyIcon: Icons.table_chart_rounded,
        emptyTitle: 'No Middle exams yet',
        builder: (list) => AppDataTable<_ClassSuccess>(
          rows: list,
          columns: [
            AppColumn(label: 'Class', cell: (r) => Text(r.className)),
            AppColumn(label: 'Exam', cell: (r) => Text(r.examName)),
            AppColumn(
              label: 'Passed',
              numeric: true,
              cell: (r) => Text('${r.passed}'),
            ),
            AppColumn(
              label: 'Failed',
              numeric: true,
              cell: (r) => Text('${r.failed}'),
            ),
            AppColumn(
              label: 'Average %',
              numeric: true,
              cell: (r) => Text(formatPercent(r.averagePercent)),
              sortBy: (r) => r.averagePercent,
            ),
          ],
        ),
      ),
    );
  }
}

class FailStudentsPage extends ConsumerWidget {
  const FailStudentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(_failProvider);
    return PageScaffold(
      title: 'Fail Students',
      subtitle: 'Middle students below the $kPassPercentage% pass threshold.',
      child: AsyncView<List<_FailRow>>(
        value: rows,
        refresh: _failProvider,
        emptyIcon: Icons.check_circle_outline_rounded,
        emptyTitle: 'No failing students',
        builder: (list) => AppDataTable<_FailRow>(
          rows: list,
          columns: [
            AppColumn(label: 'Student', cell: (r) => Text(r.studentName)),
            AppColumn(label: 'Class', cell: (r) => Text(r.className)),
            AppColumn(
              label: 'Percentage',
              numeric: true,
              cell: (r) => Text(formatPercent(r.percentage)),
              sortBy: (r) => r.percentage,
            ),
          ],
        ),
      ),
    );
  }
}
