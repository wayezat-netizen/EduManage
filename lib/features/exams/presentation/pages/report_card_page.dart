/// Report Card — shared screen (built once, role-aware). Admin picks a
/// curriculum → exam → student and views the card; the Student sees only their
/// own (pass [studentId]).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/exam.dart';
import '../../domain/entities/exam_result.dart';
import '../controllers/exam_list_controller.dart';
import '../controllers/exam_providers.dart';
import '../exam_format.dart';
import '../widgets/report_card_view.dart';

import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../student/presentation/controllers/student_providers.dart';

class ReportCardPage extends ConsumerStatefulWidget {
  const ReportCardPage({super.key, this.studentId});

  /// When set, the page shows only this student's own card (Student role).
  final String? studentId;

  @override
  ConsumerState<ReportCardPage> createState() => _ReportCardPageState();
}

class _ReportCardPageState extends ConsumerState<ReportCardPage> {
  String _curriculum = examCurricula.first;
  String _reportPeriod = 'Term report';
  Exam? _exam;
  StudentExamResult? _pickedStudent;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final isStudent = user?.role == AppRole.student;
    if (widget.studentId != null || isStudent) {
      final resolvedStudentId =
          widget.studentId ?? ref.watch(currentStudentIdProvider);
      if (resolvedStudentId == null) {
        return const PageScaffold(
          title: 'Report Card',
          subtitle: 'Generate a student’s term report card.',
          child: EmptyState(
            icon: Icons.description_rounded,
            title: 'No student selected',
            message: 'We couldn’t determine which student to show.',
          ),
        );
      }
      return _StudentOwnCard(studentId: resolvedStudentId);
    }

    final exams = ref.watch(examListControllerProvider(_curriculum));
    final results = _exam == null
        ? null
        : ref.watch(examResultsProvider(_exam!));

    return PageScaffold(
      title: 'Report Card',
      subtitle: 'Generate a student’s term report card.',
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
                  child: DropdownButtonFormField<String>(
                    initialValue: _curriculum,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Curriculum',
                      isDense: true,
                    ),
                    items: [
                      for (final c in examCurricula)
                        DropdownMenuItem(
                          value: c,
                          child: Text(curriculumLabel(c)),
                        ),
                    ],
                    onChanged: (c) => setState(() {
                      _curriculum = c!;
                      _exam = null;
                      _pickedStudent = null;
                    }),
                  ),
                ),
                SizedBox(
                  width: 240,
                  child: exams.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (e, _) => Text('Error: $e'),
                    data: (list) => list.isEmpty
                        ? _NoExamsField(curriculum: _curriculum)
                        : DropdownButtonFormField<Exam>(
                            initialValue: _exam,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Exam',
                              isDense: true,
                            ),
                            hint: const Text('Select exam'),
                            items: [
                              for (final e in list)
                                DropdownMenuItem(
                                  value: e,
                                  child: Text('${e.className} · ${e.termName}'),
                                ),
                            ],
                            onChanged: (e) => setState(() {
                              _exam = e;
                              _pickedStudent = null;
                            }),
                          ),
                  ),
                ),
                if (exams.valueOrNull?.isEmpty ?? false)
                  _CreateFinalTermExamsButton(curriculum: _curriculum),
                SizedBox(
                  width: 220,
                  child: (results?.valueOrNull != null)
                      ? DropdownButtonFormField<StudentExamResult>(
                          initialValue: _pickedStudent,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Student',
                            isDense: true,
                          ),
                          hint: const Text('Select student'),
                          items: [
                            for (final r in results!.value!)
                              DropdownMenuItem(
                                value: r,
                                child: Text(r.studentName),
                              ),
                          ],
                          onChanged: (r) => setState(() => _pickedStudent = r),
                        )
                  : const SizedBox(),
                ),
                SizedBox(
                  width: 180,
                  child: DropdownButtonFormField<String>(
                    initialValue: _reportPeriod,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Report period',
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Term report', child: Text('Term report')),
                      DropdownMenuItem(value: 'August 2026', child: Text('August 2026')),
                      DropdownMenuItem(value: 'September 2026', child: Text('September 2026')),
                      DropdownMenuItem(value: 'October 2026', child: Text('October 2026')),
                    ],
                    onChanged: (value) => setState(() => _reportPeriod = value!),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (_exam != null && _pickedStudent != null)
            ReportCardView(
              exam: _exam!,
              result: _pickedStudent!,
              reportPeriod: _reportPeriod == 'Term report'
                  ? _exam!.termName
                  : _reportPeriod,
            )
          else
            const EmptyState(
              icon: Icons.description_rounded,
              title: 'Pick an exam and student',
              message:
                  'Select a curriculum, exam and student to view the card.',
            ),
        ],
      ),
    );
  }
}

class _NoExamsField extends StatelessWidget {
  const _NoExamsField({required this.curriculum});

  final String curriculum;

  @override
  Widget build(BuildContext context) => InputDecorator(
        decoration: const InputDecoration(labelText: 'Exam', isDense: true),
        child: Text('No ${curriculumLabel(curriculum)} exams yet'),
      );
}

class _CreateFinalTermExamsButton extends ConsumerWidget {
  const _CreateFinalTermExamsButton({required this.curriculum});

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

/// The Student role's own report card — no pickers, resolves their class exam.
class _StudentOwnCard extends ConsumerWidget {
  const _StudentOwnCard({required this.studentId});

  final String studentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final examAsync = ref.watch(studentExamProvider(studentId));
    return PageScaffold(
      title: 'Report Card',
      subtitle: 'Your latest term report card.',
      child: AsyncView<Exam?>(
        value: examAsync,
        refresh: studentExamProvider(studentId),
        builder: (exam) {
          if (exam == null) {
            return const EmptyState(
              icon: Icons.description_rounded,
              title: 'No report card yet',
              message: 'Your exam results are not available yet.',
            );
          }
          final card = ref.watch(
            reportCardProvider((exam: exam, studentId: studentId)),
          );
          return AsyncView<StudentExamResult?>(
            value: card,
            refresh: reportCardProvider((exam: exam, studentId: studentId)),
            builder: (result) => result == null
                ? const EmptyState(
                    icon: Icons.description_rounded,
                    title: 'No results recorded',
                  )
                : ReportCardView(exam: exam, result: result),
          );
        },
      ),
    );
  }
}

class ReportCardRouteData {
  const ReportCardRouteData({required this.exam, required this.result});

  final Exam exam;
  final StudentExamResult result;
}

class ReportCardDetailPage extends StatelessWidget {
  const ReportCardDetailPage({super.key, required this.data});

  /// Null when the route was reached without its `extra` — a browser refresh
  /// or a pasted link. The card cannot be rebuilt from the URL alone, so the
  /// page says so instead of crashing.
  final ReportCardRouteData? data;

  @override
  Widget build(BuildContext context) {
    final data = this.data;
    if (data == null) {
      return const PageScaffold(
        title: 'Report Card Detail',
        subtitle: 'Open a report card from the Results list.',
        child: EmptyState(
          icon: Icons.description_rounded,
          title: 'No report card to show',
          message:
              'This page is opened from a row in the Results list. Go back to '
              'Results and pick a student.',
        ),
      );
    }
    return PageScaffold(
      title: 'Report Card Detail',
      subtitle: '${data.result.studentName} — ${data.exam.termName}',
      action: AppButton(
        label: 'Back',
        variant: AppButtonVariant.ghost,
        icon: Icons.arrow_back_rounded,
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: ReportCardView(exam: data.exam, result: data.result),
    );
  }
}
