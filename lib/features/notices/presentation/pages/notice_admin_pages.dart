/// Admin Notice Board pages (audit §7): Notice (all), Saved Notice (bookmarked),
/// Add Notice (compose), Student Notice (class-targeted). All share the one
/// [noticesControllerProvider] — the shared notices module, driven role-aware.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../students/presentation/controllers/student_providers.dart';
import '../../../teachers/presentation/controllers/staff_list_controller.dart';
import '../../domain/entities/notice.dart';
import '../controllers/notice_providers.dart';
import '../widgets/notice_ui.dart';

String _d(DateTime d) => '${d.day}/${d.month}/${d.year}';

class _NoticeList extends ConsumerWidget {
  const _NoticeList() : savedOnly = false, audience = null;
  const _NoticeList.saved() : savedOnly = true, audience = null;
  const _NoticeList.students() : savedOnly = false, audience = 'students';

  final bool savedOnly;
  final String? audience;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notices = ref.watch(noticesControllerProvider);
    return AsyncView<List<Notice>>(
      value: notices,
      refresh: noticesControllerProvider,
      emptyIcon: Icons.campaign_rounded,
      emptyTitle: 'No notices',
      builder: (all) {
        final rows = all.where((n) {
          if (savedOnly && !n.saved) return false;
          if (audience == 'students' &&
              n.audience != 'students' &&
              n.targetClass == null) {
            return false;
          }
          return true;
        }).toList();
        if (rows.isEmpty) {
          return const EmptyState(
            icon: Icons.inbox_rounded,
            title: 'Nothing here yet',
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
    );
  }
}

class NoticePage extends StatelessWidget {
  const NoticePage({super.key});

  @override
  Widget build(BuildContext context) => const PageScaffold(
    title: 'Notice',
    subtitle: 'All posted notices (pinned first).',
    child: _NoticeList(),
  );
}

class SavedNoticePage extends StatelessWidget {
  const SavedNoticePage({super.key});

  @override
  Widget build(BuildContext context) => const PageScaffold(
    title: 'Saved Notice',
    subtitle: 'Notices you have bookmarked.',
    child: _NoticeList.saved(),
  );
}

class StudentNoticePage extends StatelessWidget {
  const StudentNoticePage({super.key});

  @override
  Widget build(BuildContext context) => const PageScaffold(
    title: 'Student Notice',
    subtitle: 'Notices targeted to students / specific classes.',
    child: _NoticeList.students(),
  );
}

/// Add Notice — compose form (audit §7: Subject, "Notice for", Description,
/// Schedule; class targeting makes it a Student Notice).
class AddNoticePage extends ConsumerStatefulWidget {
  const AddNoticePage({super.key});

  @override
  ConsumerState<AddNoticePage> createState() => _AddNoticePageState();
}

/// Audience modes for the admin compose form (spec §1). Mapped to the
/// [Notice.audience] + target fields on submit.
enum _AudienceMode {
  all('all', 'All Users'),
  teachers('teachers', 'Teachers Only'),
  students('students', 'Students Only'),
  specificClass('class', 'Specific Class'),
  specificSection('section', 'Specific Section'),
  specificStudent('student', 'Specific Student'),
  specificTeacher('teacher', 'Specific Teacher');

  const _AudienceMode(this.id, this.label);
  final String id;
  final String label;
}

class _AddNoticePageState extends ConsumerState<AddNoticePage> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _attachment = TextEditingController();

  _AudienceMode _mode = _AudienceMode.all;
  String _category = 'General';
  String _priority = 'normal';
  String? _targetClass;

  /// Targets are picked from the live roster / staff list / section catalogue,
  /// never typed. They used to be free-text fields, so "Ayaan" or a mistyped
  /// admission number produced a notice addressed to a student the app could
  /// never resolve — the notice existed and reached nobody.
  String? _targetSection;
  String? _targetStudentId;
  String? _targetTeacherId;
  DateTime? _publishOn;
  DateTime? _expiresOn;

  static const _categories = [
    'General',
    'Exam',
    'Fee',
    'Event',
    'Sports',
    'Homework',
    'Announcement',
  ];

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _attachment.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    if (_title.text.trim().isEmpty || _body.text.trim().isEmpty) {
      AppSnackbar.warning(context, 'Title and description are required.');
      return;
    }
    // Resolve the audience mode → base audience + target fields.
    final (audience, targetClass, targetSection, targetStudent, targetTeacher) =
        switch (_mode) {
          _AudienceMode.all => ('all', null, null, null, null),
          _AudienceMode.teachers => ('teachers', null, null, null, null),
          _AudienceMode.students => ('students', null, null, null, null),
          _AudienceMode.specificClass => (
            'students',
            _targetClass,
            null,
            null,
            null,
          ),
          _AudienceMode.specificSection => (
            'students',
            _targetClass,
            _targetSection,
            null,
            null,
          ),
          _AudienceMode.specificStudent => (
            'students',
            null,
            null,
            _targetStudentId,
            null,
          ),
          _AudienceMode.specificTeacher => (
            'teachers',
            null,
            null,
            null,
            _targetTeacherId,
          ),
        };

    // A targeted notice with no target chosen would broadcast to everyone —
    // the opposite of what the admin asked for.
    final missingTarget = switch (_mode) {
      _AudienceMode.specificClass => targetClass == null,
      _AudienceMode.specificSection => targetClass == null,
      _AudienceMode.specificStudent => targetStudent == null,
      _AudienceMode.specificTeacher => targetTeacher == null,
      _ => false,
    };
    if (missingTarget) {
      AppSnackbar.warning(context, 'Choose who this notice is for.');
      return;
    }

    await ref
        .read(noticesControllerProvider.notifier)
        .addNotice(
          title: _title.text.trim(),
          body: _body.text.trim(),
          audience: audience,
          category: _category,
          priority: _priority,
          scheduledFor: _publishOn,
          expiresAt: _expiresOn,
          attachmentName: _text(_attachment),
          createdBy:
              ref.read(authControllerProvider).valueOrNull?.fullName ??
              'Admin Office',
          targetClass: targetClass,
          targetSection: targetSection,
          targetStudentId: targetStudent,
          targetTeacherId: targetTeacher,
        );
    if (!mounted) return;
    _title.clear();
    _body.clear();
    _attachment.clear();
    setState(() {
      _mode = _AudienceMode.all;
      _category = 'General';
      _priority = 'normal';
      _targetClass = null;
      _targetSection = null;
      _targetStudentId = null;
      _targetTeacherId = null;
      _publishOn = null;
      _expiresOn = null;
    });
    AppSnackbar.success(context, 'Notice posted.');
  }

  static String? _text(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  @override
  Widget build(BuildContext context) {
    final classes = ref.watch(classesListProvider);
    return PageScaffold(
      title: 'Add Notice',
      subtitle: 'Compose a notice and choose exactly who should see it.',
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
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
            _twoUp(
              DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final c in _categories)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (v) => setState(() => _category = v ?? 'General'),
              ),
              DropdownButtonFormField<String>(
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
            const SizedBox(height: 12),
            DropdownButtonFormField<_AudienceMode>(
              initialValue: _mode,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Audience'),
              items: [
                for (final m in _AudienceMode.values)
                  DropdownMenuItem(value: m, child: Text(m.label)),
              ],
              onChanged: (v) =>
                  setState(() => _mode = v ?? _AudienceMode.all),
            ),
            ..._audienceTargets(classes),
            const SizedBox(height: 12),
            _twoUp(
              _DateField(
                label: 'Publish date',
                value: _publishOn,
                hint: 'Publish now',
                onPick: (d) => setState(() => _publishOn = d),
              ),
              _DateField(
                label: 'Expiry date',
                value: _expiresOn,
                hint: 'No expiry',
                onPick: (d) => setState(() => _expiresOn = d),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _attachment,
              decoration: const InputDecoration(
                labelText: 'Attachment (optional)',
                hintText: 'e.g. datesheet.pdf',
                prefixIcon: Icon(Icons.attach_file_rounded, size: 18),
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: AppButton(
                label: 'Post Notice',
                icon: Icons.campaign_rounded,
                onPressed: _post,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The conditional target inputs shown for the chosen audience mode.
  List<Widget> _audienceTargets(AsyncValue<List<Map<String, dynamic>>> classes) {
    Widget classDropdown() => classes.maybeWhen(
      data: (list) => DropdownButtonFormField<String?>(
        initialValue: _targetClass,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Class'),
        items: [
          const DropdownMenuItem(value: null, child: Text('Select a class')),
          for (final c in list)
            DropdownMenuItem(
              value: c['name'] as String,
              child: Text(c['name'] as String),
            ),
        ],
        onChanged: (v) => setState(() => _targetClass = v),
      ),
      orElse: () => const SizedBox.shrink(),
    );

    // Section names come from the school's own section catalogue, so the value
    // stored matches what a student's roster row carries.
    Widget sectionDropdown() => ref
        .watch(sectionsListProvider)
        .maybeWhen(
          data: (list) => DropdownButtonFormField<String?>(
            initialValue: _targetSection,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Section'),
            items: [
              const DropdownMenuItem(
                value: null,
                child: Text('Whole class'),
              ),
              for (final s in list)
                DropdownMenuItem(
                  value: s['name'] as String,
                  child: Text(s['name'] as String),
                ),
            ],
            onChanged: (v) => setState(() => _targetSection = v),
          ),
          orElse: () => const SizedBox.shrink(),
        );

    // The value stored is the roster id, which is what the student's Notices
    // screen matches on — a typed name matched nothing.
    Widget studentDropdown() => ref
        .watch(studentsProvider)
        .when(
          loading: () => const LinearProgressIndicator(minHeight: 2),
          error: (e, _) => Text('Could not load the roster: $e'),
          data: (list) => DropdownButtonFormField<String?>(
            initialValue: _targetStudentId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Student',
              prefixIcon: Icon(Icons.person_outline_rounded, size: 18),
            ),
            items: [
              const DropdownMenuItem(
                value: null,
                child: Text('Select a student'),
              ),
              for (final s in list)
                DropdownMenuItem(
                  value: s.id,
                  child: Text(
                    s.className == null || s.className!.isEmpty
                        ? s.displayName
                        : '${s.displayName} · ${s.className}',
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _targetStudentId = v),
          ),
        );

    Widget teacherDropdown() => ref
        .watch(staffListControllerProvider)
        .when(
          loading: () => const LinearProgressIndicator(minHeight: 2),
          error: (e, _) => Text('Could not load the staff list: $e'),
          data: (list) => DropdownButtonFormField<String?>(
            initialValue: _targetTeacherId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Teacher',
              prefixIcon: Icon(Icons.person_outline_rounded, size: 18),
            ),
            items: [
              const DropdownMenuItem(
                value: null,
                child: Text('Select a teacher'),
              ),
              for (final s in list)
                DropdownMenuItem(value: s.id, child: Text(s.fullName)),
            ],
            onChanged: (v) => setState(() => _targetTeacherId = v),
          ),
        );

    return switch (_mode) {
      _AudienceMode.specificClass => [
        const SizedBox(height: 12),
        classDropdown(),
      ],
      _AudienceMode.specificSection => [
        const SizedBox(height: 12),
        _twoUp(classDropdown(), sectionDropdown()),
      ],
      _AudienceMode.specificStudent => [
        const SizedBox(height: 12),
        studentDropdown(),
      ],
      _AudienceMode.specificTeacher => [
        const SizedBox(height: 12),
        teacherDropdown(),
      ],
      _ => const [],
    };
  }

  /// Two controls side by side on wide screens, stacked on narrow ones.
  Widget _twoUp(Widget a, Widget b) => LayoutBuilder(
    builder: (context, c) => c.maxWidth < 460
        ? Column(
            children: [a, const SizedBox(height: 12), b],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: a),
              const SizedBox(width: 12),
              Expanded(child: b),
            ],
          ),
  );
}

/// A tap-to-pick date field styled like the other inputs (dummy-ready — stores
/// a plain [DateTime]).
class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.hint,
    required this.onPick,
  });

  final String label;
  final DateTime? value;
  final String hint;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () async {
        final now = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? now,
          firstDate: now.subtract(const Duration(days: 1)),
          lastDate: now.add(const Duration(days: 365)),
        );
        if (picked != null) onPick(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today_rounded, size: 18),
        ),
        child: Text(value == null ? hint : _d(value!)),
      ),
    );
  }
}
