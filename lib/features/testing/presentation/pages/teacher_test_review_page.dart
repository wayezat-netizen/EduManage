library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/test_submission.dart';
import '../../../../core/widgets/widgets.dart';
import '../controllers/test_submission_providers.dart';

class TeacherTestReviewPage extends ConsumerWidget {
  const TeacherTestReviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submissionsAsync = ref.watch(teacherSubmissionsProvider);

    return PageScaffold(
      title: 'Test Submissions',
      subtitle: 'Review and grade tests submitted by your students.',
      icon: Icons.fact_check_rounded,
      child: submissionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load submissions',
          message: '$e',
        ),
        data: (rows) => rows.isEmpty
            ? const EmptyState(
                icon: Icons.upload_file_outlined,
                title: 'No submissions yet',
              )
            : AppDataTable<TestSubmission>(
                rows: rows,
                columns: [
                  AppColumn(label: 'Student', cell: (s) => Text(s.studentName)),
                  AppColumn(label: 'Class', cell: (s) => Text(s.className)),
                  AppColumn(label: 'Subject', cell: (s) => Text(s.subjectName)),
                  AppColumn(label: 'File', cell: (s) => Text(s.fileName)),
                  AppColumn(
                    label: 'Status',
                    cell: (s) => StatusBadge(
                      s.status == 'graded' ? 'Graded' : 'Submitted',
                      tone: s.status == 'graded'
                          ? BadgeTone.success
                          : BadgeTone.warning,
                    ),
                  ),
                  AppColumn(
                    label: 'Marks',
                    cell: (s) => Text(
                      s.status == 'graded'
                          ? '${s.marksObtained?.toStringAsFixed(0) ?? '-'} / ${s.maxMarks.toStringAsFixed(0)}'
                          : '-',
                    ),
                  ),
                  AppColumn(
                    label: '',
                    cell: (s) => TextButton.icon(
                      onPressed: () => _grade(context, ref, s),
                      icon: const Icon(Icons.grade_rounded, size: 16),
                      label: Text(s.status == 'graded' ? 'Re-grade' : 'Grade'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _grade(
    BuildContext context,
    WidgetRef ref,
    TestSubmission s,
  ) async {
    final marksCtrl = TextEditingController(
      text: s.marksObtained?.toStringAsFixed(0) ?? '',
    );
    final remarksCtrl = TextEditingController(text: s.remarks ?? '');

    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('Grade - ${s.studentName}'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${s.subjectName} - ${s.fileName}'),
              const SizedBox(height: 12),
              TextField(
                controller: marksCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Marks obtained (out of ${s.maxMarks.toStringAsFixed(0)})',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: remarksCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Remarks'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final marks = double.tryParse(marksCtrl.text.trim());
              if (marks == null || marks < 0 || marks > s.maxMarks) {
                AppSnackbar.warning(
                  context,
                  'Enter valid marks (0-${s.maxMarks.toStringAsFixed(0)}).',
                );
                return;
              }
              try {
                await ref
                    .read(testSubmissionControllerProvider.notifier)
                    .gradeTest(
                      submissionId: s.id,
                      studentId: s.studentId,
                      marksObtained: marks,
                      remarks: remarksCtrl.text.trim(),
                    );
              } catch (e) {
                if (context.mounted) {
                  AppSnackbar.error(context, 'Could not save the grade: $e');
                }
                return;
              }
              if (!context.mounted) return;
              Navigator.pop(dialog);
              AppSnackbar.success(context, 'Grade saved.');
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    marksCtrl.dispose();
    remarksCtrl.dispose();
  }
}
