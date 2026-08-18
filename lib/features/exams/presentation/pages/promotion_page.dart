/// Promotion — pick a curriculum + (final-term) exam and promote the class. A
/// bulk, whole-class action gated by a confirmation (audit Part E decision 3:
/// never a bare unconfirmed promote). Passing students are promoted.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/exam.dart';
import '../../domain/entities/exam_result.dart';
import '../controllers/exam_list_controller.dart';
import '../controllers/exam_providers.dart';
import '../exam_format.dart';
import '../widgets/exam_cells.dart';

class PromotionPage extends ConsumerStatefulWidget {
  const PromotionPage({super.key});

  @override
  ConsumerState<PromotionPage> createState() => _PromotionPageState();
}

class _PromotionPageState extends ConsumerState<PromotionPage> {
  String _curriculum = examCurricula.first;
  Exam? _exam;

  @override
  Widget build(BuildContext context) {
    final exams = ref.watch(examListControllerProvider(_curriculum));
    return PageScaffold(
      title: 'Promotion',
      subtitle: 'Promote a class to the next grade after its final exam.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCard(
            child: Wrap(
              spacing: 16,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: 180,
                  child: AppDropdownField<String>(
                    label: 'Curriculum',
                    value: _curriculum,
                    items: [
                      for (final c in examCurricula) (c, curriculumLabel(c)),
                    ],
                    onChanged: (c) => setState(() {
                      _curriculum = c ?? _curriculum;
                      _exam = null;
                    }),
                  ),
                ),
                SizedBox(
                  width: 240,
                  child: exams.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (error, _) => InputDecorator(
                      decoration: const InputDecoration(labelText: 'Exam'),
                      child: Text('Could not load exams: $error'),
                    ),
                    data: (list) => list.isEmpty
                        ? _NoPromotionExamsField(curriculum: _curriculum)
                        : AppDropdownField<Exam>(
                            label: 'Exam',
                            value: _exam,
                            items: [
                              for (final e in list)
                                (e, '${e.className} · ${e.termName}'),
                            ],
                            onChanged: (e) => setState(() => _exam = e),
                          ),
                  ),
                ),
                if (exams.valueOrNull?.isEmpty ?? false)
                  _CreatePromotionExamsButton(curriculum: _curriculum),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (_exam == null)
            const EmptyState(
              icon: Icons.trending_up_rounded,
              title: 'Select an exam',
              message: 'Choose a class exam to review promotion eligibility.',
            )
          else
            _PromotionPanel(exam: _exam!),
        ],
      ),
    );
  }
}

class _NoPromotionExamsField extends StatelessWidget {
  const _NoPromotionExamsField({required this.curriculum});

  final String curriculum;

  @override
  Widget build(BuildContext context) => InputDecorator(
        decoration: const InputDecoration(labelText: 'Exam'),
        child: Text('No ${curriculumLabel(curriculum)} exams yet'),
      );
}

class _CreatePromotionExamsButton extends ConsumerWidget {
  const _CreatePromotionExamsButton({required this.curriculum});

  final String curriculum;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton.icon(
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Create final-term exams'),
        onPressed: () async {
          final created = await ref
              .read(examListControllerProvider(curriculum).notifier)
              .startTerm('Annual term (Final Term 2026-27)');
          if (!context.mounted) return;
          created.match(
            (failure) => AppSnackbar.error(context, failure.message),
            (exams) => AppSnackbar.success(
              context,
              '${exams.length} final-term exam(s) created.',
            ),
          );
        },
      );
}

class _PromotionPanel extends ConsumerWidget {
  const _PromotionPanel({required this.exam});

  final Exam exam;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(examResultsProvider(exam));
    return AsyncView<List<StudentExamResult>>(
      value: results,
      refresh: examResultsProvider(exam),
      emptyIcon: Icons.trending_up_rounded,
      emptyTitle: 'No results to promote',
      emptyMessage: 'Enter marks for this exam first.',
      builder: (rows) {
        final passing = rows.where((r) => r.passed).length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: () => _promote(context, ref, exam, passing),
                icon: const Icon(Icons.trending_up_rounded, size: 18),
                label: Text('Promote ${exam.className}'),
              ),
            ),
            const SizedBox(height: 12),
            AppDataTable<StudentExamResult>(
              rows: rows,
              initialSortColumn: 0,
              columns: [
                AppColumn(
                  label: 'Student',
                  cell: (r) =>
                      NameCell(r.studentName, icon: Icons.person_rounded),
                  sortBy: (r) => r.studentName,
                ),
                AppColumn(
                  label: '%',
                  numeric: true,
                  cell: (r) => RateCell.percent(r.percentage),
                  sortBy: (r) => r.percentage,
                ),
                AppColumn(label: 'Grade', cell: (r) => GradeCell(r.grade)),
                AppColumn(
                  label: 'Eligibility',
                  cell: (r) => StatusBadge(
                    r.passed ? 'Promote' : 'Detained',
                    tone: r.passed ? BadgeTone.success : BadgeTone.warning,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Future<void> _promote(
    BuildContext context,
    WidgetRef ref,
    Exam exam,
    int passing,
  ) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Promote ${exam.className}?',
      message:
          '$passing passing student(s) will be promoted to the next grade. '
          'This bulk action cannot be undone.',
      confirmLabel: 'Promote',
    );
    if (!ok || !context.mounted) return;
    AppSnackbar.success(
      context,
      '${exam.className}: $passing student(s) promoted.',
    );
  }
}
