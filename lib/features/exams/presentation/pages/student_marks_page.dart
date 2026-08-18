/// Marks & Grades — the Student role's own read-only view of their latest exam:
/// per-subject marks with pass/fail, plus their overall percentage and grade.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/exam.dart';
import '../../domain/entities/exam_result.dart';
import '../controllers/exam_providers.dart';
import '../exam_format.dart';
import '../widgets/exam_cells.dart';

import '../../../student/presentation/controllers/student_providers.dart';

class StudentMarksPage extends ConsumerWidget {
  const StudentMarksPage({super.key, this.studentId});

  final String? studentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resolvedStudentId = studentId ?? ref.watch(currentStudentIdProvider);

    // If we still don't have a student id, show an empty state instead of
    // proceeding with a null value (avoids the String? vs String errors).
    if (resolvedStudentId == null) {
      return const PageScaffold(
        title: 'Marks & Grades',
        subtitle: 'Your subject marks for the latest term exam.',
        child: EmptyState(
          icon: Icons.grade_rounded,
          title: 'No student selected',
          message: 'We could not determine which student to show marks for.',
        ),
      );
    }

    final examAsync = ref.watch(studentExamProvider(resolvedStudentId));
    return PageScaffold(
      title: 'Marks & Grades',
      subtitle: 'Your subject marks for the latest term exam.',
      child: AsyncView<Exam?>(
        value: examAsync,
        refresh: studentExamProvider(resolvedStudentId),
        builder: (exam) {
          if (exam == null) {
            return const EmptyState(
              icon: Icons.grade_rounded,
              title: 'No marks yet',
              message: 'Your exam marks are not available yet.',
            );
          }
          final card = ref.watch(
            reportCardProvider((exam: exam, studentId: resolvedStudentId)),
          );
          return AsyncView<StudentExamResult?>(
            value: card,
            refresh: reportCardProvider((
              exam: exam,
              studentId: resolvedStudentId,
            )),
            builder: (result) {
              if (result == null) {
                return const EmptyState(
                  icon: Icons.grade_rounded,
                  title: 'No marks recorded',
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Summary(exam: exam, result: result),
                  const SizedBox(height: 16),
                  AppDataTable<SubjectScore>(
                    rows: result.scores,
                    columns: [
                      AppColumn(
                        label: 'Subject',
                        cell: (s) => NameCell(
                          s.subjectName,
                          icon: Icons.menu_book_rounded,
                        ),
                      ),
                      AppColumn(
                        label: 'Marks',
                        numeric: true,
                        cell: (s) => MarksCell(s.obtained, s.maxMarks, curriculumType: s.curriculumType),
                      ),
                      AppColumn(
                        label: 'Result',
                        cell: (s) => StatusBadge(
                          s.passed ? 'PASS' : 'FAIL',
                          tone: s.passed ? BadgeTone.success : BadgeTone.danger,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.exam, required this.result});

  final Exam exam;
  final StudentExamResult result;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${exam.name} · ${exam.termName}',
                  style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
                ),
                Text(
                  exam.className,
                  style: TextStyle(color: t.gray, fontSize: 13),
                ),
              ],
            ),
          ),
          _kpi('Percentage', formatPercent(result.percentage), t),
          const SizedBox(width: 24),
          _kpi('Grade', result.grade, t),
        ],
      ),
    );
  }

  Widget _kpi(String label, String value, AppTokens t) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(label, style: TextStyle(color: t.gray, fontSize: 12)),
      Text(
        value,
        style: TextStyle(
          color: t.royal,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}
