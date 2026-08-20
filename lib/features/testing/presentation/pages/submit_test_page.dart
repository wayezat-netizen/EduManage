library;

import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../student/presentation/controllers/student_providers.dart';
import '../../domain/entities/test_submission.dart';
import '../controllers/test_submission_providers.dart';

class SubmitTestPage extends ConsumerWidget {
  const SubmitTestPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studentAsync = ref.watch(currentStudentProvider);
    final studentId = ref.watch(currentStudentIdProvider);

    return studentAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(24),
        child: EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load',
          message: '$e',
        ),
      ),
      data: (student) {
        // Assignments/homework/test submissions are scoped to the roster
        // section, not the broader grade (`students.class_id`).
        final classId = student?.sectionId ?? student?.classId;
        final className = student?.sectionName ?? student?.className;
        if (classId == null || studentId.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: EmptyState(
              icon: Icons.class_outlined,
              title: 'No class assigned',
            ),
          );
        }
        final subjectsAsync = ref.watch(classSubjectsProvider(classId));
        final submissionsAsync =
            ref.watch(studentSubmissionsProvider(studentId));

        return PageScaffold(
          title: 'Submit a Test',
          subtitle: 'Pick a subject and upload your quiz or assignment file.',
          icon: Icons.upload_file_rounded,
          child: subjectsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load subjects',
              message: '$e',
            ),
            data: (allSubjects) {
              final mySubjects = allSubjects;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            mySubjects.isEmpty
                                ? 'No subjects found for your class yet.'
                                : 'Submit a test/quiz/assignment file for any of your subjects.',
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: mySubjects.isEmpty
                              ? null
                              : () => _openSubmitDialog(
                                    context,
                                    ref,
                                    studentId: studentId,
                                    studentName: student!.fullName,
                                    classId: classId,
                                    className: className ?? '',
                                    subjects: mySubjects,
                                  ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Submit a Test'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'My Submissions',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).extension<AppTokens>()!.text,
                    ),
                  ),
                  const SizedBox(height: 10),
                  submissionsAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => EmptyState(
                      icon: Icons.error_outline_rounded,
                      title: 'Could not load submissions',
                      message: '$e',
                    ),
                    data: (rows) => rows.isEmpty
                        ? const EmptyState(
                            icon: Icons.upload_file_outlined,
                            title: 'No tests submitted yet',
                          )
                        : Column(
                            children: [
                              for (final s in rows) _SubmissionRow(submission: s),
                            ],
                          ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _openSubmitDialog(
    BuildContext context,
    WidgetRef ref, {
    required String studentId,
    required String studentName,
    required String classId,
    required String className,
    required List<String> subjects,
  }) async {
    String subject = subjects.first;
    String? fileName;
    Uint8List? fileBytes;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setLocal) => AlertDialog(
          title: const Text('Submit a Test'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: subject,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  items: [
                    for (final s in subjects)
                      DropdownMenuItem(value: s, child: Text(s)),
                  ],
                  onChanged: (v) => setLocal(() => subject = v ?? subject),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => guardedAction(
                    context,
                    () async {
                      final result = await FilePicker.platform.pickFiles(
                        type: FileType.custom,
                        allowedExtensions: const ['pdf', 'doc', 'docx', 'jpg', 'png'],
                        withData: true,
                      );
                      if (result != null && result.files.isNotEmpty) {
                        final file = result.files.first;
                        setLocal(() {
                          fileName = file.name;
                          fileBytes = file.bytes;
                        });
                      }
                    },
                    failureMessage: 'Could not open the file picker',
                  ),
                  icon: const Icon(Icons.attach_file_rounded, size: 18),
                  label: Text(fileName ?? 'Choose file'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (fileName == null) {
                  AppSnackbar.warning(context, 'Choose a file first.');
                  return;
                }
                try {
                  await ref
                      .read(testSubmissionControllerProvider.notifier)
                      .submitTest(
                        studentId: studentId,
                        studentName: studentName,
                        classId: classId,
                        className: className,
                        subjectName: subject,
                        fileName: fileName!,
                        fileBytes: fileBytes,
                      );
                } catch (e) {
                  if (context.mounted) {
                    AppSnackbar.error(context, 'Could not submit: $e');
                  }
                  return;
                }
                if (!context.mounted) return;
                Navigator.pop(dialogContext);
                AppSnackbar.success(context, 'Test submitted for $subject.');
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubmissionRow extends StatelessWidget {
  const _SubmissionRow({required this.submission});
  final TestSubmission submission;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final graded = submission.status == 'graded';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(submission.subjectName,
                      style: TextStyle(fontWeight: FontWeight.w700, color: t.text)),
                  const SizedBox(height: 2),
                  Text(submission.fileName,
                      style: TextStyle(fontSize: 12, color: t.gray)),
                  if (graded) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Marks: ${submission.marksObtained?.toStringAsFixed(0) ?? '-'} / '
                      '${submission.maxMarks.toStringAsFixed(0)}'
                      '${(submission.remarks?.isNotEmpty ?? false) ? ' - ${submission.remarks}' : ''}',
                      style: TextStyle(
                          fontSize: 12, color: t.green, fontWeight: FontWeight.w600),
                    ),
                  ],
                ],
              ),
            ),
            StatusBadge(
              graded ? 'Graded' : 'Submitted',
              tone: graded ? BadgeTone.success : BadgeTone.info,
            ),
          ],
        ),
      ),
    );
  }
}
