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
import '../../domain/repositories/student_repository.dart';
import '../controllers/student_providers.dart';
import '../widgets/student_detail_dialog.dart';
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
  String _search = '';
  int? _birthdayMonth;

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
            search: _search,
            birthdayMonth: _birthdayMonth,
            onSection: (v) => setState(() {
              _sectionId = v;
              _classId = null;
            }),
            onClass: (v) => setState(() => _classId = v),
            onSearch: (v) => setState(() => _search = v),
            onBirthday: (v) => setState(() => _birthdayMonth = v),
          ),
          if (filter == null) const SizedBox(height: 16),
          AsyncView<List<Student>>(
            value: students,
            refresh: studentsProvider,
            emptyIcon: Icons.people_outline_rounded,
            emptyTitle: 'No students',
            builder: (all) {
              final q = _search.trim().toLowerCase();
              final rows = all.where((s) {
                if (filter != null) return s.status == filter;
                if (s.status != StudentStatus.active) return false;
                if (_sectionId != null && s.sectionId != _sectionId) return false;
                if (_classId != null && s.classId != _classId) return false;
                if (_birthdayMonth != null &&
                    s.dateOfBirth?.month != _birthdayMonth) {
                  return false;
                }
                if (q.isNotEmpty) {
                  final hay =
                      '${s.fullName} ${s.rollNumber ?? ''} ${s.bFormCnic ?? ''}'
                          .toLowerCase();
                  if (!hay.contains(q)) return false;
                }
                return true;
              }).toList();
              if (rows.isEmpty) {
                return const EmptyState(
                  icon: Icons.filter_alt_off_rounded,
                  title: 'No students match',
                );
              }
              return _StudentTable(rows: rows, statusFilter: filter);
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
    required this.search,
    required this.birthdayMonth,
    required this.onSection,
    required this.onClass,
    required this.onSearch,
    required this.onBirthday,
  });

  final String? sectionId;
  final String? classId;
  final String search;
  final int? birthdayMonth;
  final ValueChanged<String?> onSection;
  final ValueChanged<String?> onClass;
  final ValueChanged<String> onSearch;
  final ValueChanged<int?> onBirthday;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(sectionsListProvider);
    final classes = ref.watch(classesListProvider);
    return AppCard(
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 260,
            child: TextFormField(
              initialValue: search,
              decoration: const InputDecoration(
                labelText: 'Search',
                hintText: 'Name, roll #, or CNIC',
                isDense: true,
                prefixIcon: Icon(Icons.search_rounded, size: 18),
              ),
              onChanged: onSearch,
            ),
          ),
          SizedBox(
            width: 200,
            child: DropdownButtonFormField<int?>(
              initialValue: birthdayMonth,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: "Students' Birthdays",
                isDense: true,
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('Any month')),
                for (var m = 1; m <= 12; m++)
                  DropdownMenuItem(value: m, child: Text(_months[m - 1])),
              ],
              onChanged: onBirthday,
            ),
          ),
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
  const _StudentTable({required this.rows, this.statusFilter});

  final List<Student> rows;
  final String? statusFilter;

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
        AppColumn(label: 'Father', cell: (s) => Text(s.fatherName ?? '—')),
        // Status views surface their own defining metadata as a column.
        if (statusFilter == StudentStatus.expelled)
          AppColumn(
            label: 'Reason',
            cell: (s) => Text(s.expulsionReason ?? '—'),
          )
        else if (statusFilter == StudentStatus.graduated)
          AppColumn(
            label: 'Grad. Year',
            cell: (s) => Text(s.graduationYear?.toString() ?? '—'),
          )
        else if (statusFilter == StudentStatus.frozen)
          AppColumn(
            label: 'Hold Reason',
            cell: (s) => Text(s.freezeReason ?? '—'),
          )
        else
          AppColumn(
            label: 'Status',
            cell: (s) => StatusBadge.forStatus(s.status),
          ),
        AppColumn(
          label: '',
          cell: (s) => _RowActions(student: s, statusFilter: statusFilter),
        ),
      ],
    );
  }
}

class _RowActions extends ConsumerWidget {
  const _RowActions({required this.student, this.statusFilter});

  final Student student;
  final String? statusFilter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'View',
          icon: const Icon(Icons.visibility_outlined, size: 18),
          onPressed: () => showStudentDetail(context, student),
        ),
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
          itemBuilder: (_) => _menuItems(),
        ),
      ],
    );
  }

  /// Menu is status-aware: the active roster gets lifecycle transitions; each
  /// status view gets its return-path action (Re-Open / Unfreeze).
  List<PopupMenuEntry<String>> _menuItems() => switch (statusFilter) {
        StudentStatus.rejected => const [
            PopupMenuItem(value: '_reopen', child: Text('Re-Open')),
            PopupMenuItem(value: '_delete', child: Text('Delete')),
          ],
        StudentStatus.expelled => const [
            PopupMenuItem(value: '_reopen', child: Text('Re-Open')),
            PopupMenuItem(value: '_delete', child: Text('Delete')),
          ],
        StudentStatus.frozen => const [
            PopupMenuItem(value: '_unfreeze', child: Text('Unfreeze')),
            PopupMenuItem(
                value: StudentStatus.expelled, child: Text('Expel / Left')),
            PopupMenuItem(value: '_delete', child: Text('Delete')),
          ],
        StudentStatus.graduated => const [
            PopupMenuItem(value: '_delete', child: Text('Delete')),
          ],
        _ => const [
            PopupMenuItem(value: 'transfer', child: Text('Transfer')),
            PopupMenuItem(value: StudentStatus.frozen, child: Text('Freeze')),
            PopupMenuItem(
                value: StudentStatus.graduated, child: Text('Graduate')),
            PopupMenuItem(
                value: StudentStatus.expelled, child: Text('Expel / Left')),
            PopupMenuItem(value: '_delete', child: Text('Delete')),
          ],
      };

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    String action,
  ) async {
    switch (action) {
      case 'transfer':
        return _transfer(context, ref);
      case '_delete':
        return _delete(context, ref);
      case '_reopen':
        return _reopen(context, ref);
      case '_unfreeze':
        return _setStatus(context, ref, StudentStatus.active, verb: 'unfreeze');
      case StudentStatus.expelled:
        return _expel(context, ref);
      case StudentStatus.graduated:
        return _graduate(context, ref);
      case StudentStatus.frozen:
        return _freeze(context, ref);
    }
  }

  Future<void> _reopen(BuildContext context, WidgetRef ref) =>
      _setStatus(context, ref, StudentStatus.active, verb: 're-open');

  /// Expel / Left — captures a required free-text reason (audit §B.2).
  Future<void> _expel(BuildContext context, WidgetRef ref) async {
    final snack = _snacker(context);
    final reason = await _promptText(
      context,
      title: 'Expel / Left — ${student.fullName}',
      label: 'Reason',
      hint: 'e.g. FEE DEFAULTER, JOINING ANOTHER INSTITUTE',
    );
    if (reason == null) return;
    await ref.read(studentRepositoryProvider).setStatus(
          id: student.id,
          status: StudentStatus.expelled,
          expulsionReason: reason,
        );
    ref.invalidate(studentsProvider);
    snack('${student.fullName} marked as expelled/left.');
  }

  /// Graduate — captures the graduation year (audit §B.2).
  Future<void> _graduate(BuildContext context, WidgetRef ref) async {
    final snack = _snacker(context);
    final yearText = await _promptText(
      context,
      title: 'Graduate — ${student.fullName}',
      label: 'Graduation Year',
      initial: DateTime.now().year.toString(),
      keyboardType: TextInputType.number,
    );
    if (yearText == null) return;
    await ref.read(studentRepositoryProvider).setStatus(
          id: student.id,
          status: StudentStatus.graduated,
          graduationYear:
              int.tryParse(yearText.trim()) ?? DateTime.now().year,
        );
    ref.invalidate(studentsProvider);
    snack('${student.fullName} graduated.');
  }

  /// Freeze — captures an optional hold reason.
  Future<void> _freeze(BuildContext context, WidgetRef ref) async {
    final snack = _snacker(context);
    final reason = await _promptText(
      context,
      title: 'Freeze — ${student.fullName}',
      label: 'Hold Reason (optional)',
      allowEmpty: true,
    );
    if (reason == null) return;
    await ref.read(studentRepositoryProvider).setStatus(
          id: student.id,
          status: StudentStatus.frozen,
          freezeReason: reason.isEmpty ? null : reason,
        );
    ref.invalidate(studentsProvider);
    snack('${student.fullName} frozen.');
  }

  Future<void> _setStatus(
    BuildContext context,
    WidgetRef ref,
    String status, {
    required String verb,
  }) async {
    final snack = _snacker(context);
    final ok = await ConfirmDialog.show(
      context,
      title: 'Confirm',
      message: 'Are you sure you want to $verb ${student.fullName}?',
      confirmLabel: 'Confirm',
    );
    if (!ok) return;
    await ref
        .read(studentRepositoryProvider)
        .setStatus(id: student.id, status: status);
    ref.invalidate(studentsProvider);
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
    final classes = ref.read(classesListProvider).asData?.value ?? const [];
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
    // Move the student to the new class, preserving all other fields.
    await ref.read(studentRepositoryProvider).updateStudent(
          id: student.id,
          input: _inputFrom(student, classId: target),
          status: student.status,
        );
    ref.invalidate(studentsProvider);
    snack('${student.fullName} transferred.');
  }

  /// A small single-field text prompt; returns null on cancel.
  Future<String?> _promptText(
    BuildContext context, {
    required String title,
    required String label,
    String? hint,
    String? initial,
    bool allowEmpty = false,
    TextInputType? keyboardType,
  }) {
    final controller = TextEditingController(text: initial ?? '');
    return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: keyboardType,
            decoration: InputDecoration(labelText: label, hintText: hint),
            onChanged: (_) => setLocal(() {}),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: (!allowEmpty && controller.text.trim().isEmpty)
                  ? null
                  : () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text('Confirm'),
            ),
          ],
        ),
      ),
    );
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

/// Builds a [StudentInput] from an existing [Student], optionally overriding
/// the class — used by the in-place transfer path.
StudentInput _inputFrom(Student s, {String? classId}) => StudentInput(
      fullName: s.fullName,
      firstName: s.firstName,
      lastName: s.lastName,
      bFormCnic: s.bFormCnic,
      nationality: s.nationality,
      email: s.email,
      gender: s.gender,
      dateOfBirth: s.dateOfBirth,
      rollNumber: s.rollNumber,
      registrationNumber: s.registrationNumber,
      classId: classId ?? s.classId,
      sectionId: s.sectionId,
      admissionDate: s.admissionDate,
      entryTestDate: s.entryTestDate,
      entryTestResult: s.entryTestResult,
      marksPercent: s.marksPercent,
      hasScholarship: s.hasScholarship,
      isHostelStudent: s.isHostelStudent,
      fatherName: s.fatherName,
      fatherCnic: s.fatherCnic,
      fatherJob: s.fatherJob,
      motherName: s.motherName,
      motherJob: s.motherJob,
      guardianPhone: s.guardianPhone,
      address: s.address,
    );
