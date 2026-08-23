/// Students (admin) — the roster, consistent with Attendance / Finance /
/// Examination (same shared students). A filterable table with add / edit /
/// status-change / transfer / delete. Reused for the status views (Rejected,
/// Expelled / Left, Graduated, Freezed) by passing [statusFilter].
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../school_setup/domain/entities/school_class.dart';
import '../../../school_setup/domain/entities/section.dart';
import '../../../school_setup/presentation/controllers/class_providers.dart';
import '../../../school_setup/presentation/controllers/section_providers.dart'
    as school_setup;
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

class StudentsOverviewPage extends ConsumerStatefulWidget {
  const StudentsOverviewPage({super.key, this.statusFilter, this.initialQuery});

  /// When set, the page shows only students in this [StudentStatus] and drops
  /// the Add action (status views are read/manage-only).
  final String? statusFilter;

  /// Seeds the search box — this is how the dashboard's global search hands
  /// its query over (`/admin/students?q=…`). Without it the page opened
  /// unfiltered and the search silently did nothing.
  final String? initialQuery;

  @override
  ConsumerState<StudentsOverviewPage> createState() =>
      _StudentsOverviewPageState();
}

class _StudentsOverviewPageState extends ConsumerState<StudentsOverviewPage> {
  String? _classId;
  late String _search = widget.initialQuery?.trim() ?? '';
  late final TextEditingController _searchController =
      TextEditingController(text: _search);

  @override
  void didUpdateWidget(StudentsOverviewPage old) {
    super.didUpdateWidget(old);
    // go_router reuses this State when only the query string changes, so a
    // second search from the dashboard would otherwise keep the first query.
    if (widget.initialQuery != old.initialQuery) {
      _search = widget.initialQuery?.trim() ?? '';
      _searchController.text = _search;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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
  Widget build(BuildContext context) {
    final students = ref.watch(studentsProvider);
    // This is deliberately the same School Setup source as the Classes page.
    // A student directory must never keep a separate hard-coded class list.
    final schoolClasses = ref.watch(classesProvider).valueOrNull ?? const <SchoolClass>[];
    final schoolSections =
        ref.watch(school_setup.sectionsProvider).valueOrNull ??
        const <Section>[];
    // In the live schema, a student belongs to a `sections` row, while the
    // School Setup Classes page lists the parent `classes` rows. Keep the
    // directory on the same roster unit as students so its counts and taps
    // cannot be keyed to different ids.
    final liveClassSections =
        ref.watch(classSectionsProvider).valueOrNull ?? const <ClassSections>[];
    final filter = widget.statusFilter;
    final t = Theme.of(context).extension<AppTokens>()!;

    String? currentClassName;
    if (_classId != null) {
      final match = schoolClasses.where((c) => c.id == _classId);
      currentClassName = match.isNotEmpty
          ? match.first.name
          // Database-backed rosters carry the name on the student row.
          : students.valueOrNull
                ?.where((s) => s.classId == _classId)
                .firstOrNull
                ?.className;
    }

    final (title, subtitle) = filter == null
        ? (_classId != null
              ? (
                  currentClassName ?? 'Class Roster',
                  'Roster list of enrolled students.',
                )
              : (_search.trim().isNotEmpty
                    ? (
                        'Search Results',
                        'Matching students across all sections.',
                      )
                    : (
                        'Student By Sections/Classes',
                        'Select a campus class to view details, or search globally.',
                      )))
        : _titles[filter] ?? ('Students', '');

    return PageScaffold(
      title: title,
      subtitle: subtitle,
      // Adding is allowed against the school database too, now that the remote
      // repository really inserts (it used to refuse, so the button was hidden
      // rather than left to fail).
      action: filter == null
          ? FilledButton.icon(
              onPressed: () => Navigator.of(
                context,
              ).push<void>(appPageRoute((_) => const StudentFormDialog())),
              icon: const Icon(Icons.person_add_rounded),
              label: const Text('Add Student'),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (filter == null) ...[
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: LayoutBuilder(
                builder: (context, c) {
                  final searchField = AppSearchField(
                    key: ValueKey(_classId),
                    controller: _searchController,
                    hintText: _classId != null
                        ? 'Search in this class (name, roll #, CNIC)…'
                        : 'Global search by name, roll # or father…',
                    onChanged: (v) => setState(() => _search = v),
                  );
                  if (_classId == null) return searchField;

                  final back = TextButton.icon(
                    onPressed: () => setState(() {
                      _classId = null;
                      _search = '';
                      _searchController.clear();
                    }),
                    icon: const Icon(Icons.arrow_back_rounded, size: 16),
                    label: const Text('Back to Sections'),
                    style: TextButton.styleFrom(
                      foregroundColor: t.royal,
                      textStyle: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  );

                  // The Back button is a fixed ~170px; below this the search
                  // box it sits beside would be starved to a few characters,
                  // so the two stack instead.
                  if (c.maxWidth < 560) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [back, const SizedBox(height: 10), searchField],
                    );
                  }
                  return Row(
                    children: [
                      back,
                      const SizedBox(width: 16),
                      Container(width: 1, height: 24, color: t.border),
                      const SizedBox(width: 16),
                      Expanded(child: searchField),
                    ],
                  );
                },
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
                  final hay =
                      '${s.fullName} ${s.rollNumber ?? ''} ${s.fatherName ?? ''}'
                          .toLowerCase();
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
                    final hay =
                        '${s.fullName} ${s.rollNumber ?? ''} ${s.fatherName ?? ''}'
                            .toLowerCase();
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

              return _buildSectionsGrid(
                all,
                schoolClasses,
                schoolSections,
                liveClassSections,
                t,
              );
            },
          ),
        ],
      ),
    );
  }

  /// Builds the directory from School Setup's sections and classes, including
  /// classes with no enrolled student yet (such as ECE I).
  List<_ClassGroup> _groupsFor(
    List<SchoolClass> classes,
    List<Section> sections,
  ) {
    final sectionNames = {for (final section in sections) section.id: section.name};
    final byGroup = <String, List<SchoolClass>>{};
    for (final schoolClass in classes) {
      if (schoolClass.isLocked) continue;
      final group = schoolClass.sectionName ??
          sectionNames[schoolClass.sectionId] ??
          schoolClass.department ??
          'Classes';
      byGroup.putIfAbsent(group, () => <SchoolClass>[]).add(schoolClass);
    }
    final titles = byGroup.keys.toList()..sort(_compareAcademicNames);
    return [
      for (final title in titles)
        _ClassGroup(
          title,
          (byGroup[title]!..sort((a, b) => _compareAcademicNames(a.name, b.name)))
              .map((schoolClass) => schoolClass.id)
              .toList(),
        ),
    ];
  }

  Widget _buildSectionsGrid(
    List<Student> allStudents,
    List<SchoolClass> schoolClasses,
    List<Section> schoolSections,
    List<ClassSections> liveClassSections,
    AppTokens t,
  ) {
    final studentCounts = <String, int>{};
    if (liveClassSections.isEmpty) {
      for (final schoolClass in schoolClasses) {
        studentCounts[schoolClass.id] = schoolClass.studentCount;
      }
    }
    for (final s in allStudents) {
      if (s.status == StudentStatus.active && s.classId != null) {
        studentCounts[s.classId!] = (studentCounts[s.classId!] ?? 0) + 1;
      }
    }
    final classNames = {
      for (final schoolClass in schoolClasses) schoolClass.id: schoolClass.name,
      for (final group in liveClassSections)
        for (final section in group.sections) section.id: section.name,
      // Real class names win — the roster may be coming from the database.
      for (final s in allStudents)
        if (s.classId != null && s.className != null) s.classId!: s.className!,
    };
    final groups = liveClassSections.isNotEmpty
        ? [
            for (final group in liveClassSections)
              _ClassGroup(
                group.name,
                group.sections.map((section) => section.id).toList(),
              ),
          ]
        : _groupsFor(schoolClasses, schoolSections);

    // A Wrap rather than a fixed-extent GridView: each card sizes to the number
    // of classes it holds, so no group is clipped and — crucially — no card
    // needs its own inner scrollable. An inner ListView here swallowed the
    // mouse wheel on desktop and fought the page scroll on touch.
    return LayoutBuilder(
      builder: (context, c) {
        // Compact tiles: most groups hold only a handful of sections, so wide
        // 400px columns left most of each card empty. ~240px fits 5-6 across a
        // desktop pane and keeps the cards close to their content.
        const gap = 16.0;
        final columns = (c.maxWidth / 240).floor().clamp(1, 6);
        final width = (c.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final group in groups)
              SizedBox(
                width: width,
                child: _classGroupCard(group, studentCounts, classNames, t),
              ),
          ],
        );
      },
    );
  }

  Widget _classGroupCard(
    _ClassGroup group,
    Map<String, int> studentCounts,
    Map<String, String> classNames,
    AppTokens t,
  ) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      child: ConstrainedBox(
        // Keep compact groups aligned in a desktop row without giving their
        // contents a large, empty fixed-height panel.
        constraints: const BoxConstraints(minHeight: 88),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 3,
                  height: 15,
                  decoration: BoxDecoration(
                    color: t.royal,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    group.title,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: t.navy,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Divider(color: t.border, height: 1),
            const SizedBox(height: 4),
            for (final cid in group.classIds)
              InkWell(
                onTap: () => setState(() {
                  _classId = cid;
                  _search = '';
                  _searchController.clear();
                }),
                hoverColor: t.royalLight.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(t.radiusSm),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          classNames[cid] ?? cid,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: t.royal,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: t.blueLt,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${studentCounts[cid] ?? 0}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: t.royal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Alphabetical order puts Grade 10 before Grade 6. Keep ECE first, then
/// compare the first grade number so the directory follows the academic order.
int _compareAcademicNames(String a, String b) {
  final aEce = a.toLowerCase().contains('ece');
  final bEce = b.toLowerCase().contains('ece');
  if (aEce != bEce) return aEce ? -1 : 1;
  final aNumber = _academicNumber(a);
  final bNumber = _academicNumber(b);
  if (aNumber != null && bNumber != null && aNumber != bNumber) {
    return aNumber.compareTo(bNumber);
  }
  if (aNumber != null && bNumber == null) return -1;
  if (aNumber == null && bNumber != null) return 1;
  return a.compareTo(b);
}

int? _academicNumber(String value) =>
    int.tryParse(RegExp(r'\d+').firstMatch(value)?.group(0) ?? '');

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
          cell: (s) => NameCell(
            s.fullName,
            subtitle: s.registrationNumber,
            icon: Icons.person_rounded,
          ),
          sortBy: (s) => s.fullName.toLowerCase(),
        ),
        AppColumn(
          label: 'Roll #',
          cell: (s) => ValueCell(s.rollNumber),
          sortBy: (s) => s.rollNumber ?? '',
        ),
        AppColumn(
          label: 'Class',
          cell: (s) => ValueCell(s.className),
          sortBy: (s) => s.className ?? '',
        ),
        AppColumn(label: 'Section', cell: (s) => ValueCell(s.sectionName)),
        AppColumn(
          label: 'Father',
          cell: (s) => ValueCell(s.fatherName, maxWidth: 200),
        ),
        // Status views surface their own defining metadata as a column.
        if (statusFilter == StudentStatus.expelled)
          AppColumn(
            label: 'Reason',
            cell: (s) => ValueCell(s.expulsionReason, maxWidth: 220),
          )
        else if (statusFilter == StudentStatus.graduated)
          AppColumn(
            label: 'Grad. Year',
            numeric: true,
            cell: (s) => ValueCell(s.graduationYear?.toString()),
          )
        else if (statusFilter == StudentStatus.frozen)
          AppColumn(
            label: 'Hold Reason',
            cell: (s) => ValueCell(s.freezeReason, maxWidth: 220),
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
            appPageRoute((_) => StudentFormDialog(existing: student)),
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
    try {
      await ref
          .read(studentRepositoryProvider)
          .setStatus(id: student.id, status: status);
    } catch (e) {
      // A refused write must never be reported as a change that happened.
      if (context.mounted) AppSnackbar.error(context, 'Could not update: $e');
      return;
    }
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
    try {
      await ref.read(studentRepositoryProvider).deleteStudent(student.id);
    } catch (e) {
      if (context.mounted) AppSnackbar.error(context, 'Could not delete: $e');
      return;
    }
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
