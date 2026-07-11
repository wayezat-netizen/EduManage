/// Students (admin) — the roster, consistent with Attendance / Finance /
/// Examination (same shared students). A filterable table with add / edit /
/// status-change / transfer / delete. Reused for the status views (Rejected,
/// Expelled / Left, Graduated, Freezed) by passing [statusFilter].
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/repositories/mock/mock_student_data.dart';
import '../../domain/entities/student.dart';
import '../controllers/student_providers.dart';
import '../widgets/student_form_dialog.dart';

class StudentsOverviewPage extends ConsumerStatefulWidget {
  const StudentsOverviewPage({super.key, this.statusFilter});

  /// When set, the page shows only students in this [StudentStatus] and drops
  /// the Add action (status views are read/manage-only).
  final String? statusFilter;

  @override
  ConsumerState<StudentsOverviewPage> createState() =>
      _StudentsOverviewPageState();
}

class _StudentsOverviewPageState extends ConsumerState<StudentsOverviewPage> {
  String? _sectionId;
  String? _classId;

  static const _titles = <String, (String, String)>{
    StudentStatus.rejected: ('Rejected', 'Students whose admission was rejected.'),
    StudentStatus.expelled: ('Expelled / Left', 'Students who have left the school.'),
    StudentStatus.graduated: ('Graduated', 'Students who have graduated.'),
    StudentStatus.frozen: ('Freezed', 'Students on a temporary hold.'),
  };

  @override
  Widget build(BuildContext context) {
    final students = ref.watch(studentsProvider);
    final filter = widget.statusFilter;
    final (title, subtitle) = filter == null
        ? ('Students', 'All students, grouped by section and class.')
        : _titles[filter] ?? ('Students', '');

    return PageScaffold(
      title: title,
      subtitle: subtitle,
      action: filter == null
          ? FilledButton.icon(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const StudentFormDialog(),
              ),
              icon: const Icon(Icons.person_add_rounded),
              label: const Text('Add Student'),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (filter == null) _Filters(
            sectionId: _sectionId,
            classId: _classId,
            onSection: (v) => setState(() {
              _sectionId = v;
              _classId = null;
            }),
            onClass: (v) => setState(() => _classId = v),
          ),
          if (filter == null) const SizedBox(height: 16),
          AsyncView<List<Student>>(
            value: students,
            refresh: studentsProvider,
            emptyIcon: Icons.people_outline_rounded,
            emptyTitle: 'No students',
            builder: (all) {
              final rows = all.where((s) {
                if (filter != null) return s.status == filter;
                if (s.status != StudentStatus.active) return false;
                if (_sectionId != null && s.sectionId != _sectionId) return false;
                if (_classId != null && s.classId != _classId) return false;
                return true;
              }).toList();
              if (rows.isEmpty) {
                return const EmptyState(
                  icon: Icons.filter_alt_off_rounded,
                  title: 'No students match',
                );
              }
              return _StudentTable(rows: rows);
            },
          ),
        ],
      ),
    );
  }
}

class _Filters extends ConsumerWidget {
  const _Filters({
    required this.sectionId,
    required this.classId,
    required this.onSection,
    required this.onClass,
  });

  final String? sectionId;
  final String? classId;
  final ValueChanged<String?> onSection;
  final ValueChanged<String?> onClass;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(sectionsListProvider);
    final classes = ref.watch(classesListProvider);
    return AppCard(
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        children: [
          SizedBox(
            width: 220,
            child: sections.maybeWhen(
              data: (list) => DropdownButtonFormField<String?>(
                initialValue: sectionId,
                isExpanded: true,
                decoration:
                    const InputDecoration(labelText: 'Section', isDense: true),
                items: [
                  const DropdownMenuItem(value: null, child: Text('All sections')),
                  for (final s in list)
                    DropdownMenuItem(
                        value: s['id'] as String, child: Text(s['name'] as String)),
                ],
                onChanged: onSection,
              ),
              orElse: () => const LinearProgressIndicator(),
            ),
          ),
          SizedBox(
            width: 220,
            child: classes.maybeWhen(
              data: (list) => DropdownButtonFormField<String?>(
                initialValue: classId,
                isExpanded: true,
                decoration:
                    const InputDecoration(labelText: 'Class', isDense: true),
                items: [
                  const DropdownMenuItem(value: null, child: Text('All classes')),
                  for (final c in list)
                    DropdownMenuItem(
                        value: c['id'] as String, child: Text(c['name'] as String)),
                ],
                onChanged: onClass,
              ),
              orElse: () => const LinearProgressIndicator(),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentTable extends ConsumerWidget {
  const _StudentTable({required this.rows});

  final List<Student> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppDataTable<Student>(
      rows: rows,
      initialSortColumn: 0,
      columns: [
        AppColumn(
          label: 'Name',
          cell: (s) => Text(s.fullName),
          sortBy: (s) => s.fullName,
        ),
        AppColumn(label: 'Roll #', cell: (s) => Text(s.rollNumber ?? '—')),
        AppColumn(
          label: 'Class',
          cell: (s) => Text(s.className ?? '—'),
          sortBy: (s) => s.className ?? '',
        ),
        AppColumn(label: 'Section', cell: (s) => Text(s.sectionName ?? '—')),
        AppColumn(label: 'Father', cell: (s) => Text(s.guardianName ?? '—')),
        AppColumn(
          label: 'Status',
          cell: (s) => StatusBadge.forStatus(s.status),
        ),
        AppColumn(
          label: '',
          cell: (s) => _RowActions(student: s),
        ),
      ],
    );
  }
}

class _RowActions extends ConsumerWidget {
  const _RowActions({required this.student});

  final Student student;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Edit',
          icon: const Icon(Icons.edit_outlined, size: 18),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => StudentFormDialog(existing: student),
          ),
        ),
        PopupMenuButton<String>(
          tooltip: 'More',
          icon: const Icon(Icons.more_vert_rounded, size: 18),
          onSelected: (action) => _onAction(context, ref, action),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'transfer', child: Text('Transfer')),
            PopupMenuItem(value: StudentStatus.frozen, child: Text('Freeze')),
            PopupMenuItem(value: StudentStatus.graduated, child: Text('Graduate')),
            PopupMenuItem(value: StudentStatus.expelled, child: Text('Expel / Left')),
            PopupMenuItem(value: '_delete', child: Text('Delete')),
          ],
        ),
      ],
    );
  }

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    String action,
  ) async {
    if (action == 'transfer') return _transfer(context, ref);
    if (action == '_delete') return _delete(context, ref);
    // Status change — capture the messenger before the async gap.
    final snack = _snacker(context);
    final label = switch (action) {
      StudentStatus.frozen => 'freeze',
      StudentStatus.graduated => 'graduate',
      StudentStatus.expelled => 'mark as expelled/left',
      _ => 'update',
    };
    final ok = await ConfirmDialog.show(
      context,
      title: 'Confirm',
      message: 'Are you sure you want to $label ${student.fullName}?',
      confirmLabel: 'Confirm',
      destructive: action == StudentStatus.expelled,
    );
    if (!ok) return;
    await _save(ref, status: action);
    snack('${student.fullName} updated.');
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final snack = _snacker(context);
    final ok = await ConfirmDialog.show(
      context,
      title: 'Delete student?',
      message: 'Remove ${student.fullName}? This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    await ref.read(studentRepositoryProvider).deleteStudent(student.id);
    ref.invalidate(studentsProvider);
    snack('${student.fullName} deleted.');
  }

  Future<void> _transfer(BuildContext context, WidgetRef ref) async {
    final snack = _snacker(context);
    final classes =
        ref.read(classesListProvider).asData?.value ?? const [];
    String? target;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('Transfer ${student.fullName}'),
          content: DropdownButtonFormField<String>(
            initialValue: target,
            decoration: const InputDecoration(labelText: 'New class'),
            items: [
              for (final c in classes.where((c) => c['id'] != student.classId))
                DropdownMenuItem(
                    value: c['id'] as String, child: Text(c['name'] as String)),
            ],
            onChanged: (v) => setLocal(() => target = v),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: target == null ? null : () => Navigator.pop(ctx, true),
              child: const Text('Transfer'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || target == null) return;
    await _save(ref, classId: target);
    snack('${student.fullName} transferred.');
  }

  /// Persists an update, keeping the student's other fields intact.
  Future<void> _save(WidgetRef ref, {String? status, String? classId}) async {
    await ref.read(studentRepositoryProvider).updateStudent(
          id: student.id,
          fullName: student.fullName,
          rollNumber: student.rollNumber,
          classId: classId ?? student.classId,
          sectionId: student.sectionId,
          gender: student.gender,
          dateOfBirth: student.dateOfBirth,
          guardianName: student.guardianName,
          guardianPhone: student.guardianPhone,
          status: status ?? student.status,
        );
    ref.invalidate(studentsProvider);
  }

  /// Captures the messenger + colour up front so it's safe to call after an
  /// async gap (no BuildContext used across the await).
  void Function(String) _snacker(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    final green = Theme.of(context).extension<AppTokens>()!.green;
    return (message) => messenger.showSnackBar(
          SnackBar(content: Text(message), backgroundColor: green),
        );
  }
}
