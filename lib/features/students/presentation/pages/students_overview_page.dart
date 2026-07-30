/// Students (admin) — the roster, consistent with Attendance / Finance /
/// Examination (same shared students). A filterable table with add / edit /
/// status-change / transfer / delete. Reused for the status views (Rejected,
/// Expelled / Left, Graduated, Freezed) by passing [statusFilter].
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../data/repositories/mock/mock_student_data.dart';
import '../../domain/entities/student.dart';
import '../../domain/repositories/student_repository.dart';
import '../controllers/student_providers.dart';
import '../widgets/student_detail_dialog.dart';
import '../widgets/student_form_dialog.dart';

class _ClassGroup {
  final String title;
  final List<String> classIds;
  const _ClassGroup(this.title, this.classIds);
}

const _classGroups = [
  _ClassGroup('Girls Campus - ECE & Primary', [
    'g-ece-1',
    'g-ece-2',
    'g-ece-3',
    'g-class-1',
    'g-class-2',
    'g-class-3',
    'g-class-4',
    'g-class-5',
  ]),
  _ClassGroup('Girls Campus - Middle & Secondary (SSC)', [
    'g-class-6',
    'g-class-7',
    'g-class-8',
    'g-class-9a',
    'g-class-9b',
    'g-class-10a',
    'g-class-10b',
  ]),
  _ClassGroup('Girls Campus - Higher Secondary (HSSC)', [
    'g-class-11',
    'g-class-12',
  ]),
  _ClassGroup('Boys Campus - Middle & SSC', [
    'b-class-6',
    'b-class-7',
    'b-class-8',
    'b-class-9',
  ]),
];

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
  String? _classId;
  String _search = '';

  static const _titles = <String, (String, String)>{
    StudentStatus.rejected: (
      'Rejected',
      'Students whose admission was rejected.',
    ),
    StudentStatus.expelled: (
      'Expelled / Left',
      'Students who have left the school.',
    ),
    StudentStatus.graduated: ('Graduated', 'Students who have graduated.'),
    StudentStatus.frozen: ('Freezed', 'Students on a temporary hold.'),
  };

  @override
  @override
  Widget build(BuildContext context) {
    final students = ref.watch(studentsProvider);
    final filter = widget.statusFilter;
    final t = Theme.of(context).extension<AppTokens>()!;

    String? currentClassName;
    if (_classId != null) {
      final match = roster.seedClasses.where((c) => c.id == _classId);
      if (match.isNotEmpty) {
        currentClassName = match.first.name;
      }
    }

    final (title, subtitle) = filter == null
        ? (_classId != null
            ? (currentClassName ?? 'Class Roster', 'Roster list of enrolled students.')
            : (_search.trim().isNotEmpty
                ? ('Search Results', 'Matching students across all sections.')
                : ('Student By Sections/Classes', 'Select a campus class to view details, or search globally.')))
        : _titles[filter] ?? ('Students', '');

    return PageScaffold(
      title: title,
      subtitle: subtitle,
      action: filter == null
          ? FilledButton.icon(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => const StudentFormDialog(),
                ),
              ),
              icon: const Icon(Icons.person_add_rounded),
              label: const Text('Add Student'),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (filter == null) ...[
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  if (_classId != null) ...[
                    TextButton.icon(
                      onPressed: () => setState(() {
                        _classId = null;
                        _search = '';
                      }),
                      icon: const Icon(Icons.arrow_back_rounded, size: 16),
                      label: const Text('Back to Sections'),
                      style: TextButton.styleFrom(
                        foregroundColor: t.royal,
                        textStyle: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Container(width: 1, height: 24, color: t.border),
                    const SizedBox(width: 16),
                  ],
                  Expanded(
                    child: TextFormField(
                      initialValue: _search,
                      decoration: InputDecoration(
                        hintText: _classId != null
                            ? 'Search in this class (Name, Roll #, CNIC)...'
                            : 'Global search by Name or Roll No...',
                        isDense: true,
                        prefixIcon: const Icon(Icons.search_rounded, size: 18),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                      onChanged: (v) => setState(() => _search = v),
                    ),
                  ),
                  if (_search.trim().isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => setState(() => _search = ''),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
          AsyncView<List<Student>>(
            value: students,
            refresh: studentsProvider,
            emptyIcon: Icons.people_outline_rounded,
            emptyTitle: 'No students',
            builder: (all) {
              final q = _search.trim().toLowerCase();

              if (filter != null) {
                final rows = all.where((s) => s.status == filter).toList();
                if (rows.isEmpty) {
                  return const EmptyState(
                    icon: Icons.filter_alt_off_rounded,
                    title: 'No students in this view',
                  );
                }
                return _StudentTable(rows: rows, statusFilter: filter);
              }

              if (_classId == null && q.isNotEmpty) {
                final rows = all.where((s) {
                  if (s.status != StudentStatus.active) return false;
                  final hay = '${s.fullName} ${s.rollNumber ?? ''} ${s.fatherName ?? ''}'.toLowerCase();
                  return hay.contains(q);
                }).toList();

                if (rows.isEmpty) {
                  return const EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No matching students found',
                  );
                }

                return _StudentTable(rows: rows, statusFilter: null);
              }

              if (_classId != null) {
                final rows = all.where((s) {
                  if (s.status != StudentStatus.active) return false;
                  if (s.classId != _classId) return false;
                  if (q.isNotEmpty) {
                    final hay = '${s.fullName} ${s.rollNumber ?? ''} ${s.fatherName ?? ''}'.toLowerCase();
                    return hay.contains(q);
                  }
                  return true;
                }).toList();

                if (rows.isEmpty) {
                  return const EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No students found in this class',
                  );
                }

                return _StudentTable(rows: rows, statusFilter: null);
              }

              return _buildSectionsGrid(all, t);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSectionsGrid(List<Student> allStudents, AppTokens t) {
    final studentCounts = <String, int>{};
    for (final s in allStudents) {
      if (s.status == StudentStatus.active && s.classId != null) {
        studentCounts[s.classId!] = (studentCounts[s.classId!] ?? 0) + 1;
      }
    }
    final classNames = {for (final c in roster.seedClasses) c.id: c.name};

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 400,
        mainAxisSpacing: 24,
        crossAxisSpacing: 24,
        mainAxisExtent: 360,
      ),
      itemCount: _classGroups.length,
      itemBuilder: (context, index) {
        final group = _classGroups[index];
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 4,
                    height: 18,
                    decoration: BoxDecoration(
                      color: t.royal,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      group.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: t.navy,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Divider(color: t.border),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: group.classIds.length,
                  itemBuilder: (ctx, idx) {
                    final cid = group.classIds[idx];
                    final cname = classNames[cid] ?? cid;
                    final count = studentCounts[cid] ?? 0;
                    return InkWell(
                      onTap: () => setState(() {
                        _classId = cid;
                        _search = '';
                      }),
                      hoverColor: t.royalLight.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(t.radiusSm),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              cname,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: t.royal,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: t.blueLt,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$count',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: t.royal,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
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
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => StudentFormDialog(existing: student),
            ),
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
      PopupMenuItem(value: StudentStatus.expelled, child: Text('Expel / Left')),
      PopupMenuItem(value: '_delete', child: Text('Delete')),
    ],
    StudentStatus.graduated => const [
      PopupMenuItem(value: '_delete', child: Text('Delete')),
    ],
    _ => const [
      PopupMenuItem(value: 'transfer', child: Text('Transfer')),
      PopupMenuItem(value: StudentStatus.frozen, child: Text('Freeze')),
      PopupMenuItem(value: StudentStatus.graduated, child: Text('Graduate')),
      PopupMenuItem(value: StudentStatus.expelled, child: Text('Expel / Left')),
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
    await AppFormDialog.show(
      context,
      title: 'Expel / Left — ${student.fullName}',
      fields: const [
        TextSpec(
          'reason',
          'Reason',
          required: true,
          hintText: 'e.g. FEE DEFAULTER, JOINING ANOTHER INSTITUTE',
        ),
      ],
      initialValues: const {'reason': ''},
      submitLabel: 'Confirm',
      successMessage: '${student.fullName} marked as expelled/left.',
      onSubmit: (values) async {
        await ref
            .read(studentRepositoryProvider)
            .setStatus(
              id: student.id,
              status: StudentStatus.expelled,
              expulsionReason: (values['reason'] as String).trim(),
            );
        ref.invalidate(studentsProvider);
      },
    );
  }

  /// Graduate — captures the graduation year (audit §B.2).
  Future<void> _graduate(BuildContext context, WidgetRef ref) async {
    await AppFormDialog.show(
      context,
      title: 'Graduate — ${student.fullName}',
      fields: const [
        TextSpec(
          'year',
          'Graduation Year',
          required: true,
          keyboardType: TextInputType.number,
        ),
      ],
      initialValues: {'year': DateTime.now().year.toString()},
      submitLabel: 'Confirm',
      successMessage: '${student.fullName} graduated.',
      onSubmit: (values) async {
        await ref
            .read(studentRepositoryProvider)
            .setStatus(
              id: student.id,
              status: StudentStatus.graduated,
              graduationYear:
                  int.tryParse((values['year'] as String).trim()) ??
                  DateTime.now().year,
            );
        ref.invalidate(studentsProvider);
      },
    );
  }

  /// Freeze — captures an optional hold reason.
  Future<void> _freeze(BuildContext context, WidgetRef ref) async {
    await AppFormDialog.show(
      context,
      title: 'Freeze — ${student.fullName}',
      fields: const [TextSpec('reason', 'Hold Reason (optional)')],
      initialValues: const {'reason': ''},
      submitLabel: 'Confirm',
      successMessage: '${student.fullName} frozen.',
      onSubmit: (values) async {
        final reason = (values['reason'] as String).trim();
        await ref
            .read(studentRepositoryProvider)
            .setStatus(
              id: student.id,
              status: StudentStatus.frozen,
              freezeReason: reason.isEmpty ? null : reason,
            );
        ref.invalidate(studentsProvider);
      },
    );
  }

  Future<void> _setStatus(
    BuildContext context,
    WidgetRef ref,
    String status, {
    required String verb,
  }) async {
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
    if (context.mounted) {
      AppSnackbar.success(context, '${student.fullName} updated.');
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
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
    if (context.mounted) {
      AppSnackbar.success(context, '${student.fullName} deleted.');
    }
  }

  Future<void> _transfer(BuildContext context, WidgetRef ref) async {
    final classes = ref.read(classesListProvider).asData?.value ?? const [];
    final options = classes.where((c) => c['id'] != student.classId).toList();
    await AppFormDialog.show(
      context,
      title: 'Transfer ${student.fullName}',
      fields: [
        DropdownSpec(
          'classId',
          'New class',
          required: true,
          items: [
            for (final c in options) (c['id'] as String, c['name'] as String),
          ],
        ),
      ],
      initialValues: const {'classId': null},
      submitLabel: 'Transfer',
      successMessage: '${student.fullName} transferred.',
      onSubmit: (values) async {
        final target = values['classId'] as String;
        // Move the student to the new class, preserving all other fields.
        await ref
            .read(studentRepositoryProvider)
            .updateStudent(
              id: student.id,
              input: _inputFrom(student, classId: target),
              status: student.status,
            );
        ref.invalidate(studentsProvider);
      },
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
