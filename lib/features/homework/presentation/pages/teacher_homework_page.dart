import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../cmr/presentation/controllers/cmr_providers.dart'
    show cmrClassRosterProvider;
import '../../domain/entities/homework_item.dart';
import '../../domain/entities/homework_submission.dart';
import '../controllers/homework_providers.dart';

class TeacherHomeworkPage extends ConsumerStatefulWidget {
  const TeacherHomeworkPage({super.key});

  @override
  ConsumerState<TeacherHomeworkPage> createState() => _TeacherHomeworkPageState();
}

class _TeacherHomeworkPageState extends ConsumerState<TeacherHomeworkPage> {
  HomeworkItem? _viewing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final teacherId = ref.watch(currentHomeworkTeacherIdProvider);
    final catalogAsync = ref.watch(homeworkCatalogProvider);
    final homeworkAsync = teacherId == null
        ? const AsyncValue<List<HomeworkItem>>.data([])
        : ref.watch(teacherHomeworkProvider(teacherId));

    if (_viewing != null) {
      return _SubmissionsView(item: _viewing!, onBack: () => setState(() => _viewing = null));
    }

    return PageScaffold(
      title: 'Homework',
      subtitle: 'Assign homework to your classes and review submissions.',
      action: FilledButton.icon(
        onPressed: catalogAsync.hasValue && teacherId != null
            ? () => _openAssignDialog(context, ref, catalogAsync.requireValue)
            : null,
        icon: const Icon(Icons.add_task_rounded, size: 18),
        label: const Text('Assign Homework'),
      ),
      child: homeworkAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Padding(
          padding: const EdgeInsets.all(24),
          child: EmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Could not load homework',
            message: '$e',
          ),
        ),
        data: (rows) => rows.isEmpty
          ? const EmptyState(
              icon: Icons.menu_book_outlined,
              title: 'No homework assigned yet',
              message: 'Use Assign Homework to post work for a class.',
            )
          : AppDataTable<HomeworkItem>(
              rows: rows,
              columns: [
                AppColumn(label: 'Class', cell: (h) => Text(h.className)),
                AppColumn(label: 'Subject', cell: (h) => Text(h.subjectName)),
                AppColumn(label: 'Title', cell: (h) => Text(h.title)),
                AppColumn(label: 'Due', cell: (h) => Text('${h.dueDate.day}/${h.dueDate.month}/${h.dueDate.year}')),
                AppColumn(
                  label: 'Attachment',
                  cell: (h) => h.attachmentName == null
                      ? Text('—', style: TextStyle(color: t.grayLt))
                      : Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.attach_file_rounded, size: 14, color: t.royal),
                          const SizedBox(width: 4),
                          Flexible(child: Text(h.attachmentName!, overflow: TextOverflow.ellipsis)),
                        ]),
                ),
                AppColumn(
                  label: '',
                  cell: (h) => TextButton.icon(
                    onPressed: () => setState(() => _viewing = h),
                    icon: const Icon(Icons.visibility_rounded, size: 16),
                    label: const Text('View Homework'),
                  ),
                ),
              ],
            ),
      ),
    );
  }

  Future<void> _openAssignDialog(
    BuildContext context,
    WidgetRef ref,
    HomeworkCatalog catalog,
  ) async {
    final classes = {for (final c in catalog.classes) c.id: c.name};
    final subjects = catalog.subjects;
    String? classId = classes.keys.isEmpty ? null : classes.keys.first;
    String? subject = subjects.isEmpty ? null : subjects.first;
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    DateTime dueDate = DateTime.now().add(const Duration(days: 3));
    String? attachmentName;
    Uint8List? attachmentBytes;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setLocal) => AlertDialog(
          title: const Text('Assign Homework'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: classId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Class',
                      helperText: 'Uses live sections from Supabase',
                    ),
                    items: [for (final e in classes.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                    onChanged: (v) => setLocal(() => classId = v),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: subject,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Subject'),
                    items: [for (final s in subjects) DropdownMenuItem(value: s, child: Text(s))],
                    onChanged: (v) => setLocal(() => subject = v),
                  ),
                  const SizedBox(height: 10),
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
                  const SizedBox(height: 10),
                  TextField(controller: descCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Instructions')),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: Text('Due: ${dueDate.day}/${dueDate.month}/${dueDate.year}')),
                      TextButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: dialogContext,
                            initialDate: dueDate,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 180)),
                          );
                          if (picked != null) setLocal(() => dueDate = picked);
                        },
                        child: const Text('Change'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => guardedAction(
                      context,
                      () async {
                        final result = await FilePicker.platform.pickFiles(
                          type: FileType.custom,
                          allowedExtensions: const ['pdf'],
                          withData: true,
                        );
                        if (result != null && result.files.isNotEmpty) {
                          setLocal(() {
                            attachmentName = result.files.first.name;
                            attachmentBytes = result.files.first.bytes;
                          });
                        }
                      },
                      failureMessage: 'Could not open the file picker',
                    ),
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                    label: Text(attachmentName ?? 'Attach PDF'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                if (classId == null) {
                  AppSnackbar.warning(context, 'No class found. Add sections/classes first.');
                  return;
                }
                if (subject == null) {
                  AppSnackbar.warning(context, 'No subject found. Add subjects first.');
                  return;
                }
                if (titleCtrl.text.trim().isEmpty) {
                  AppSnackbar.warning(context, 'Title is required.');
                  return;
                }
                final teacherId = ref.read(currentHomeworkTeacherIdProvider);
                if (teacherId == null) {
                  AppSnackbar.warning(context, 'Teacher profile is still loading.');
                  return;
                }
                final error = await ref.read(homeworkControllerProvider.notifier).assign(
                  teacherId: teacherId,
                  classId: classId!,
                  className: classes[classId] ?? classId!,
                  subjectName: subject!,
                  title: titleCtrl.text.trim(),
                  description: descCtrl.text.trim(),
                  dueDate: dueDate,
                  attachmentName: attachmentName,
                  attachmentBytes: attachmentBytes,
                );
                if (!context.mounted) return;
                if (error == null) {
                  Navigator.pop(dialogContext);
                  AppSnackbar.success(context, 'Homework assigned.');
                } else {
                  AppSnackbar.error(
                    context,
                    'Homework was not saved: $error',
                  );
                }
              },
              child: const Text('Assign'),
            ),
          ],
        ),
      ),
    );
    // Dialog-scoped controllers: owned here, so disposed here once the route is
    // gone. Without this every "Assign Homework" opened leaked two of them.
    titleCtrl.dispose();
    descCtrl.dispose();
  }
}

class _SubmissionsView extends ConsumerWidget {
  const _SubmissionsView({required this.item, required this.onBack});
  final HomeworkItem item;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final submissionsAsync = ref.watch(homeworkSubmissionsProvider(item.id));

    return submissionsAsync.when(
      loading: () => PageScaffold(
        title: 'Submissions — ${item.title}',
        subtitle: '${item.className} · ${item.subjectName} · Due ${item.dueDate.day}/${item.dueDate.month}/${item.dueDate.year}',
        action: OutlinedButton.icon(onPressed: onBack, icon: const Icon(Icons.arrow_back_rounded, size: 18), label: const Text('Back')),
        child: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => PageScaffold(
        title: 'Submissions — ${item.title}',
        subtitle: '${item.className} · ${item.subjectName} · Due ${item.dueDate.day}/${item.dueDate.month}/${item.dueDate.year}',
        action: OutlinedButton.icon(onPressed: onBack, icon: const Icon(Icons.arrow_back_rounded, size: 18), label: const Text('Back')),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: EmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Could not load submissions',
            message: '$e',
          ),
        ),
      ),
      data: (submissions) {
        // The real class roster, from the Students module. It used to be the
        // offline `seedRosters()` map, so "Not Submitted" listed seeded pupils
        // for every live class and never named a student who actually owed the
        // homework.
        final classRoster =
            ref.watch(cmrClassRosterProvider(item.classId)).valueOrNull ??
                const [];
        final submittedIds = submissions.map((s) => s.studentId).toSet();
        final pending =
            classRoster.where((s) => !submittedIds.contains(s.id)).toList();

        return PageScaffold(
          title: 'Submissions — ${item.title}',
          subtitle: '${item.className} · ${item.subjectName} · Due ${item.dueDate.day}/${item.dueDate.month}/${item.dueDate.year}',
          action: OutlinedButton.icon(onPressed: onBack, icon: const Icon(Icons.arrow_back_rounded, size: 18), label: const Text('Back')),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (submissions.any((s) => s.isLate))
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: t.amberLt, borderRadius: BorderRadius.circular(t.radiusSm)),
                  child: Row(
                    children: [
                      Icon(Icons.notifications_active_rounded, color: t.goldDark, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${submissions.where((s) => s.isLate).length} student(s) submitted this late.',
                          style: TextStyle(color: t.text, fontWeight: FontWeight.w600, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ),
              submissions.isEmpty
                  ? const EmptyState(icon: Icons.upload_file_outlined, title: 'No submissions yet')
                  : AppDataTable<HomeworkSubmission>(
                      rows: submissions,
                      columns: [
                        AppColumn(label: 'Student', cell: (s) => Text(s.studentName)),
                        AppColumn(label: 'File', cell: (s) => Text(s.fileName)),
                        AppColumn(
                          label: 'Submitted',
                          cell: (s) => Text('${s.submittedAt.day}/${s.submittedAt.month} ${s.submittedAt.hour}:${s.submittedAt.minute.toString().padLeft(2, '0')}'),
                        ),
                        AppColumn(
                          label: 'Status',
                          cell: (s) => StatusBadge(s.isLate ? 'Late' : 'On time', tone: s.isLate ? BadgeTone.danger : BadgeTone.success),
                        ),
                      ],
                    ),
              if (pending.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text('Not Submitted (${pending.length})', style: TextStyle(color: t.text, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [for (final s in pending) StatusBadge(s.name, tone: BadgeTone.warning)]),
              ],
            ],
          ),
        );
      },
    );
  }
}
