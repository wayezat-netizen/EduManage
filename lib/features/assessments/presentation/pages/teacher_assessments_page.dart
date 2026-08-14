library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../homework/presentation/controllers/homework_providers.dart';
import '../../../school_setup/domain/entities/term.dart';
import '../../domain/entities/assessment_item.dart';
import '../controllers/assessment_providers.dart';

class TeacherAssessmentsPage extends ConsumerWidget {
  const TeacherAssessmentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teacherId = ref.watch(currentHomeworkTeacherIdProvider);
    final catalog = ref.watch(assessmentCatalogProvider);
    final terms = ref.watch(assessmentTermsProvider);
    final items = teacherId == null
        ? const AsyncValue<List<AssessmentItem>>.data([])
        : ref.watch(teacherAssessmentsProvider(teacherId));

    return PageScaffold(
      title: 'Quizzes & Assignments',
      subtitle: 'Create as many quizzes and assignments as each class needs.',
      icon: Icons.assignment_rounded,
      action: FilledButton.icon(
        onPressed: teacherId != null && catalog.hasValue && terms.hasValue
            ? () => _openCreate(
                context,
                ref,
                teacherId,
                catalog.requireValue,
                terms.requireValue,
              )
            : null,
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Add assessment'),
      ),
      child: items.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load assessments',
          message: '$error',
        ),
        data: (rows) => rows.isEmpty
            ? const EmptyState(
                icon: Icons.assignment_outlined,
                title: 'No quizzes or assignments yet',
                message:
                    'Use Add assessment whenever you need another quiz or assignment.',
              )
            : AppDataTable<AssessmentItem>(
                rows: rows,
                columns: [
                  AppColumn(
                    label: 'Type',
                    cell: (item) => StatusBadge(
                      item.kind.label,
                      tone: item.kind == AssessmentKind.quiz
                          ? BadgeTone.info
                          : BadgeTone.neutral,
                    ),
                  ),
                  AppColumn(
                    label: 'Title',
                    cell: (item) => NameCell(
                      item.title,
                      icon: item.kind == AssessmentKind.quiz
                          ? Icons.quiz_outlined
                          : Icons.assignment_outlined,
                    ),
                  ),
                  AppColumn(
                    label: 'Class',
                    cell: (item) => ValueCell(item.className),
                  ),
                  AppColumn(
                    label: 'Subject',
                    cell: (item) => ValueCell(item.subjectName),
                  ),
                  AppColumn(
                    label: 'Term',
                    cell: (item) => ValueCell(item.termName),
                  ),
                  AppColumn(
                    label: 'Marks',
                    cell: (item) => ValueCell(
                      item.maxMarks.toStringAsFixed(
                        item.maxMarks.truncateToDouble() == item.maxMarks
                            ? 0
                            : 1,
                      ),
                    ),
                  ),
                  AppColumn(
                    label: 'Actions',
                    cell: (item) => RowActions([
                      RowAction(
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'Delete assessment',
                        danger: true,
                        onPressed: () => _delete(context, ref, item),
                      ),
                    ]),
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    AssessmentItem item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Delete assessment?'),
        content: Text('Delete “${item.title}”? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final error = await ref
        .read(assessmentItemsControllerProvider.notifier)
        .delete(item.id);
    if (!context.mounted) return;
    error == null
        ? AppSnackbar.success(context, 'Assessment deleted.')
        : AppSnackbar.error(context, error);
  }

  Future<void> _openCreate(
    BuildContext context,
    WidgetRef ref,
    String teacherId,
    HomeworkCatalog catalog,
    List<Term> terms,
  ) async {
    if (catalog.classes.isEmpty || catalog.subjects.isEmpty || terms.isEmpty) {
      AppSnackbar.warning(
        context,
        'Add a class, subject, and term before creating an assessment.',
      );
      return;
    }
    final t = Theme.of(context).extension<AppTokens>()!;
    final classes = {for (final item in catalog.classes) item.id: item.name};
    String classId = classes.keys.first;
    String subject = catalog.subjects.first;
    Term term = terms.first;
    AssessmentKind kind = AssessmentKind.quiz;
    final title = TextEditingController();
    final description = TextEditingController();
    final marks = TextEditingController(text: '10');
    DateTime? dueDate;
    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, setLocal) => AlertDialog(
          title: const Text('Add assessment'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<AssessmentKind>(
                    initialValue: kind,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: [
                      for (final value in AssessmentKind.values)
                        DropdownMenuItem(
                          value: value,
                          child: Text(value.label),
                        ),
                    ],
                    onChanged: (value) => setLocal(() => kind = value ?? kind),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: classId,
                    decoration: const InputDecoration(labelText: 'Class'),
                    items: [
                      for (final entry in classes.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                    ],
                    onChanged: (value) =>
                        setLocal(() => classId = value ?? classId),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: subject,
                    decoration: const InputDecoration(labelText: 'Subject'),
                    items: [
                      for (final value in catalog.subjects)
                        DropdownMenuItem(value: value, child: Text(value)),
                    ],
                    onChanged: (value) =>
                        setLocal(() => subject = value ?? subject),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<Term>(
                    initialValue: term,
                    decoration: const InputDecoration(labelText: 'Term'),
                    items: [
                      for (final value in terms)
                        DropdownMenuItem(value: value, child: Text(value.name)),
                    ],
                    onChanged: (value) => setLocal(() => term = value ?? term),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: title,
                    decoration: const InputDecoration(labelText: 'Title *'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: description,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Instructions (optional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: marks,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Maximum marks *',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          dueDate == null
                              ? 'No due date'
                              : 'Due: ${dueDate!.day}/${dueDate!.month}/${dueDate!.year}',
                          style: TextStyle(color: t.gray),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          final selected = await showDatePicker(
                            context: dialog,
                            initialDate: dueDate ?? DateTime.now(),
                            firstDate: DateTime.now().subtract(
                              const Duration(days: 1),
                            ),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                          );
                          if (selected != null) {
                            setLocal(() => dueDate = selected);
                          }
                        },
                        child: const Text('Set due date'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final maxMarks = double.tryParse(marks.text.trim());
                if (title.text.trim().isEmpty ||
                    maxMarks == null ||
                    maxMarks <= 0) {
                  AppSnackbar.warning(
                    context,
                    'Enter a title and valid maximum marks.',
                  );
                  return;
                }
                final error = await ref
                    .read(assessmentItemsControllerProvider.notifier)
                    .create(
                      teacherId: teacherId,
                      classId: classId,
                      className: classes[classId]!,
                      subjectName: subject,
                      termId: term.id,
                      termName: term.name,
                      kind: kind,
                      title: title.text,
                      description: description.text,
                      maxMarks: maxMarks,
                      dueDate: dueDate,
                    );
                if (!context.mounted) return;
                if (error == null) {
                  Navigator.pop(dialog);
                  AppSnackbar.success(
                    context,
                    '${kind.label} added. You can add another whenever needed.',
                  );
                } else {
                  AppSnackbar.error(context, error);
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    description.dispose();
    marks.dispose();
  }
}
