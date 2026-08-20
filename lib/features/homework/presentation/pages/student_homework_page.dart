import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../student/presentation/controllers/student_providers.dart';
import '../../domain/entities/homework_item.dart';
import '../controllers/homework_providers.dart';
import 'homework_pdf_viewer_page.dart';

class StudentHomeworkPage extends ConsumerWidget {
  const StudentHomeworkPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studentAsync = ref.watch(currentStudentProvider);
    final studentId = ref.watch(currentStudentIdProvider);

    return studentAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Padding(padding: const EdgeInsets.all(24), child: EmptyState(icon: Icons.error_outline_rounded, title: 'Could not load', message: '$e')),
      data: (student) {
        // Homework is assigned to a roster section, while `classId` is the
        // broader grade. Prefer sectionId so a Class 7-A student never sees
        // Class 7-B work.
        final classId = student?.sectionId ?? student?.classId;
        if (classId == null) {
          return const Padding(padding: EdgeInsets.all(24), child: EmptyState(icon: Icons.class_outlined, title: 'No class assigned'));
        }
        final homeworkAsync = ref.watch(classHomeworkProvider(classId));

        return homeworkAsync.when(
          loading: () => PageScaffold(
            title: 'Homework',
            subtitle: 'Assignments from your teachers.',
            child: const Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => PageScaffold(
            title: 'Homework',
            subtitle: 'Assignments from your teachers.',
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: EmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Could not load homework',
                message: '$e',
              ),
            ),
          ),
          data: (homework) => PageScaffold(
            title: 'Homework',
            subtitle: 'Assignments from your teachers.',
            child: homework.isEmpty
                ? const EmptyState(icon: Icons.menu_book_outlined, title: 'No homework assigned yet')
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final h in homework)
                        _HomeworkCard(
                          item: h,
                          studentId: studentId,
                          studentName: student!.fullName,
                        )
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _HomeworkCard extends ConsumerWidget {
  const _HomeworkCard({required this.item, required this.studentId, required this.studentName});
  final HomeworkItem item;
  final String studentId;
  final String studentName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final submittedAsync = ref.watch(hasSubmittedProvider((homeworkId: item.id, studentId: studentId)));
    final submitted = submittedAsync.valueOrNull ?? false;
    final overdue = DateTime.now().isAfter(item.dueDate);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.title, style: TextStyle(color: t.text, fontWeight: FontWeight.w700, fontSize: 14)),
                      const SizedBox(height: 2),
                      Text(item.subjectName, style: TextStyle(color: t.gray, fontSize: 12)),
                    ],
                  ),
                ),
                StatusBadge(
                  submitted ? 'Submitted' : (overdue ? 'Overdue' : 'Pending'),
                  tone: submitted ? BadgeTone.success : (overdue ? BadgeTone.danger : BadgeTone.warning),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (item.description.isNotEmpty) Text(item.description, style: TextStyle(color: t.text, fontSize: 13)),
            const SizedBox(height: 8),
            Text('Due ${item.dueDate.day}/${item.dueDate.month}/${item.dueDate.year}', style: TextStyle(color: t.gray, fontSize: 11.5)),
            const SizedBox(height: 12),
            Row(
              children: [
                if (item.attachmentName != null)
                  TextButton.icon(
                    onPressed: item.attachmentPath == null
                        ? () => AppSnackbar.info(context, 'Attachment: ${item.attachmentName}')
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => HomeworkPdfViewerPage(
                                  attachmentPath: item.attachmentPath!,
                                  title: item.title,
                                ),
                              ),
                            ),
                    icon: const Icon(Icons.attach_file_rounded, size: 16),
                    label: Text(item.attachmentName!),
                  ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: () => _pickAndSubmit(context, ref),
                  icon: const Icon(Icons.upload_file_rounded, size: 16),
                  label: Text(submitted ? 'Resubmit' : 'Submit Homework'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndSubmit(BuildContext context, WidgetRef ref) async {
    final FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'doc', 'docx'],
        withData: false,
      );
    } catch (e) {
      if (context.mounted) AppSnackbar.error(context, 'Could not open the file picker: $e');
      return;
    }
    if (result == null || result.files.isEmpty) return;
    final error = await ref.read(homeworkSubmissionControllerProvider.notifier).submit(
          homeworkId: item.id,
          studentId: studentId,
          studentName: studentName,
          fileName: result.files.first.name,
          dueDate: item.dueDate,
        );
    if (!context.mounted) return;
    error == null
        ? AppSnackbar.success(context, 'Homework submitted.')
        : AppSnackbar.error(context, 'Could not submit: $error');
  }
}
