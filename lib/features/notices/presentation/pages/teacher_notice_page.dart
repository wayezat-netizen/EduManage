/// Teacher Notices (spec §1). Teachers can VIEW notices relevant to them and
/// CREATE notices ONLY for students, scoped to the classes they are assigned to
/// (never other teachers, admin, or the whole school). Assigned classes/subjects
/// are derived live from seedAssignments() — the same source-of-truth the rest
/// of the teacher surface uses — so this stays correct when swapped to Supabase.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../homework/presentation/controllers/homework_providers.dart';
import '../../../teachers/presentation/controllers/current_staff_provider.dart';
import '../../domain/entities/notice.dart';
import '../controllers/notice_providers.dart';
import '../widgets/notice_ui.dart';

class TeacherNoticesPage extends ConsumerWidget {
  const TeacherNoticesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notices = ref.watch(noticesControllerProvider);
    final teacherName =
        ref.watch(authControllerProvider).valueOrNull?.fullName ?? 'Teacher';
    // The staff id Add Notice stores in `targetTeacherId`.
    final staffId = ref.watch(currentStaffIdProvider);

    return PageScaffold(
      title: 'Notices',
      subtitle: 'School notices for staff, and notices you post to your classes.',
      action: FilledButton.icon(
        onPressed: () => _openCompose(context, ref),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('New Notice'),
      ),
      child: AsyncView<List<Notice>>(
        value: notices,
        refresh: noticesControllerProvider,
        emptyIcon: Icons.campaign_rounded,
        emptyTitle: 'No notices',
        builder: (all) {
          // Relevant to a teacher: school-wide, teachers-only, notices this
          // teacher authored, and notices addressed to them personally. Never
          // another teacher's targeted notice.
          //
          // The personal case used to be dropped along with everyone else's:
          // any `targetTeacherId` at all was filtered out, so a notice an admin
          // sent to one teacher reached no teacher at all.
          final rows = all.where((n) {
            if (n.targetTeacherId != null) {
              return staffId != null && n.targetTeacherId == staffId;
            }
            final mine = n.createdByRole == 'teacher' && n.createdBy == teacherName;
            return n.audience == 'all' || n.audience == 'teachers' || mine;
          }).toList();

          if (rows.isEmpty) {
            return const EmptyState(
              icon: Icons.inbox_rounded,
              title: 'Nothing here yet',
              message: 'Post a notice for your class with “New Notice”.',
            );
          }
          return Column(
            children: [
              for (final n in rows) ...[
                NoticeCard(
                  notice: n,
                  onToggleSaved: () => ref
                      .read(noticesControllerProvider.notifier)
                      .toggleSaved(n.id),
                ),
                const SizedBox(height: 12),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _openCompose(BuildContext context, WidgetRef ref) async {
    final teacherName =
        ref.read(authControllerProvider).valueOrNull?.fullName ?? 'Teacher';
    late final HomeworkCatalog catalog;
    try {
      catalog = await ref.read(homeworkCatalogProvider.future);
    } catch (e) {
      if (context.mounted) {
        AppSnackbar.error(context, 'Could not load classes/subjects: $e');
      }
      return;
    }
    final classes = <String>{for (final c in catalog.classes) c.name}.toList()
      ..sort();
    final subjects = catalog.subjects;

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _TeacherComposeDialog(
        classes: classes,
        subjects: subjects,
        teacherName: teacherName,
      ),
    );
  }
}

/// Teacher compose form (spec §1 "Teacher notice form"): Title, Description,
/// Subject, Class, Section, Due Date, Attachment, Priority, Type — always
/// posted to students of the teacher's own classes.
class _TeacherComposeDialog extends ConsumerStatefulWidget {
  const _TeacherComposeDialog({
    required this.classes,
    required this.subjects,
    required this.teacherName,
  });

  final List<String> classes;
  final List<String> subjects;
  final String teacherName;

  @override
  ConsumerState<_TeacherComposeDialog> createState() =>
      _TeacherComposeDialogState();
}

class _TeacherComposeDialogState extends ConsumerState<_TeacherComposeDialog> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _section = TextEditingController();
  final _attachment = TextEditingController();

  String? _class;
  String? _subject;
  String _type = 'homework';
  String _priority = 'normal';
  DateTime? _due;
  var _submitting = false;

  @override
  void initState() {
    super.initState();
    _class = widget.classes.isNotEmpty ? widget.classes.first : null;
    _subject = widget.subjects.isNotEmpty ? widget.subjects.first : null;
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _section.dispose();
    _attachment.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    if (_title.text.trim().isEmpty || _body.text.trim().isEmpty) {
      AppSnackbar.warning(context, 'Title and description are required.');
      return;
    }
    if (_class == null) {
      AppSnackbar.warning(context, 'You have no class to post to.');
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref
          .read(noticesControllerProvider.notifier)
          .addNotice(
            title: _title.text.trim(),
            body: _body.text.trim(),
            audience: 'students', // teachers post to students only
            noticeType: _type,
            category: _typeLabel(_type),
            priority: _priority,
            subject: _subject,
            targetClass: _class,
            targetSection: _section.text.trim().isEmpty
                ? null
                : _section.text.trim(),
            dueDate: _due,
            attachmentName: _attachment.text.trim().isEmpty
                ? null
                : _attachment.text.trim(),
            createdBy: widget.teacherName,
            createdByRole: 'teacher',
          );
    } catch (e) {
      // Re-enable the button: leaving `_submitting` true stranded the teacher
      // on a permanently disabled Post button with no explanation.
      if (!mounted) return;
      setState(() => _submitting = false);
      AppSnackbar.error(context, 'Could not post the notice: $e');
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    AppSnackbar.success(context, 'Notice posted to $_class.');
  }

  static String _typeLabel(String t) => switch (t) {
    'assignment' => 'Assignment',
    'test' => 'Test',
    'reminder' => 'Reminder',
    'announcement' => 'Announcement',
    _ => 'Homework',
  };

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: 'New Notice for Students',
      icon: Icons.campaign_rounded,
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _body,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _type,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Type'),
              items: const [
                DropdownMenuItem(value: 'homework', child: Text('Homework')),
                DropdownMenuItem(
                  value: 'assignment',
                  child: Text('Assignment'),
                ),
                DropdownMenuItem(value: 'test', child: Text('Upcoming Test')),
                DropdownMenuItem(value: 'reminder', child: Text('Reminder')),
                DropdownMenuItem(
                  value: 'announcement',
                  child: Text('Announcement'),
                ),
              ],
              onChanged: (v) => setState(() => _type = v ?? 'homework'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _subject,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Subject'),
              items: [
                for (final s in widget.subjects)
                  DropdownMenuItem(value: s, child: Text(s)),
              ],
              onChanged: (v) => setState(() => _subject = v),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _class,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Class'),
                    items: [
                      for (final c in widget.classes)
                        DropdownMenuItem(value: c, child: Text(c)),
                    ],
                    onChanged: (v) => setState(() => _class = v),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _section,
                    decoration: const InputDecoration(
                      labelText: 'Section',
                      hintText: 'e.g. A',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _priority,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Priority'),
                    items: const [
                      DropdownMenuItem(value: 'low', child: Text('Low')),
                      DropdownMenuItem(value: 'normal', child: Text('Normal')),
                      DropdownMenuItem(value: 'high', child: Text('High')),
                      DropdownMenuItem(value: 'urgent', child: Text('Urgent')),
                    ],
                    onChanged: (v) => setState(() => _priority = v ?? 'normal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _due ?? now,
                        firstDate: now.subtract(const Duration(days: 1)),
                        lastDate: now.add(const Duration(days: 365)),
                      );
                      if (picked != null) setState(() => _due = picked);
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Due date',
                        suffixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                      ),
                      child: Text(
                        _due == null
                            ? 'None'
                            : '${_due!.day}/${_due!.month}/${_due!.year}',
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _attachment,
              decoration: const InputDecoration(
                labelText: 'Attachment (optional)',
                hintText: 'e.g. worksheet.pdf',
                prefixIcon: Icon(Icons.attach_file_rounded, size: 18),
              ),
            ),
          ],
        ),
      ),
      actions: [
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.text,
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
        ),
        AppButton(
          label: 'Post Notice',
          loading: _submitting,
          onPressed: _submitting ? null : _post,
        ),
      ],
    );
  }
}
