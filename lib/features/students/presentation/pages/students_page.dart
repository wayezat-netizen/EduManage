import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/student.dart';
import '../../domain/repositories/student_repository.dart';
import '../controllers/student_providers.dart';

class StudentsPage extends ConsumerStatefulWidget {
  const StudentsPage({super.key});

  @override
  ConsumerState<StudentsPage> createState() => _StudentsPageState();
}

class _StudentsPageState extends ConsumerState<StudentsPage> {
  String _query = '';
  String? _className;
  String? _status;

  @override
  Widget build(BuildContext context) {
    final studentsAsync = ref.watch(studentsProvider);
    final classesAsync = ref.watch(classesListProvider);

    return PageScaffold(
      title: 'Students',
      subtitle: 'Manage every enrolled student and their class placement.',
      breadcrumbs: const ['Students'],
      icon: Icons.groups_rounded,
      action: FilledButton.icon(
        onPressed: () => _showStudentDialog(context, ref),
        icon: const Icon(Icons.person_add_rounded, size: 18),
        label: const Text('Add Student'),
      ),
      child: AsyncView<List<Student>>(
        value: studentsAsync,
        refresh: studentsProvider,
        emptyIcon: Icons.groups_outlined,
        emptyTitle: 'No students yet',
        emptyMessage: 'Add your first student to get started.',
        builder: (students) {
          final classes = classesAsync.valueOrNull ?? const [];
          final filtered = students.where((s) {
            final haystack = '${s.fullName} ${s.email ?? ''} ${s.rollNumber ?? ''}'
                .toLowerCase();
            if (!haystack.contains(_query)) return false;
            if (_className != null && s.className != _className) return false;
            if (_status != null && s.status != _status) return false;
            return true;
          }).toList();

          return PageSection(
            title: '${students.length} enrolled students',
            subtitle: 'Search by name, email or roll number.',
            child: AppDataTable<Student>(
              rows: filtered,
              rowsPerPage: 12,
              initialSortColumn: 0,
              emptyIcon: students.isEmpty
                  ? Icons.groups_outlined
                  : Icons.filter_alt_off_rounded,
              emptyTitle:
                  students.isEmpty ? 'No students yet' : 'No matching students',
              emptyMessage: students.isEmpty
                  ? 'Add your first student to get started.'
                  : 'Nothing matches your search or filters.',
              emptyAction: students.isEmpty
                  ? FilledButton.icon(
                      onPressed: () => _showStudentDialog(context, ref),
                      icon: const Icon(Icons.person_add_rounded, size: 18),
                      label: const Text('Add Student'),
                    )
                  : null,
              header: AppToolbar(
                search: AppSearchField(
                  hintText: 'Search students…',
                  onChanged: (v) =>
                      setState(() => _query = v.trim().toLowerCase()),
                ),
                filters: [
                  if (classes.isNotEmpty)
                    AppFilterDropdown<String>(
                      label: 'Class',
                      value: _className,
                      allLabel: 'All classes',
                      items: [
                        for (final c in classes)
                          (c['name'] as String, c['name'] as String),
                      ],
                      onChanged: (v) => setState(() => _className = v),
                    ),
                  AppFilterDropdown<String>(
                    label: 'Status',
                    value: _status,
                    allLabel: 'All statuses',
                    items: const [
                      ('active', 'Active'),
                      ('inactive', 'Inactive'),
                    ],
                    onChanged: (v) => setState(() => _status = v),
                  ),
                ],
                trailing: [
                  AppResultCount(
                    shown: filtered.length,
                    total: students.length,
                    noun: 'student',
                  ),
                ],
              ),
              columns: [
                AppColumn(
                  label: 'Student',
                  sortBy: (s) => s.fullName.toLowerCase(),
                  cell: (s) => NameCell(
                    s.fullName,
                    subtitle: s.email,
                    icon: Icons.person_rounded,
                  ),
                ),
                AppColumn(
                  label: 'ID',
                  sortBy: (s) => s.rollNumber ?? '',
                  cell: (s) => ValueCell(s.rollNumber),
                ),
                AppColumn(
                  label: 'Class',
                  sortBy: (s) => s.className ?? '',
                  cell: (s) => ValueCell(s.className),
                ),
                AppColumn(
                  label: 'Status',
                  sortBy: (s) => s.status,
                  cell: (s) => StatusBadge.forStatus(s.status),
                ),
                AppColumn(
                  label: 'Enrolled',
                  sortBy: (s) =>
                      s.admissionDate ?? DateTime.fromMillisecondsSinceEpoch(0),
                  cell: (s) => DateCell(s.admissionDate),
                ),
                AppColumn(
                  label: 'Actions',
                  cell: (s) => RowActions([
                    RowAction(
                      icon: Icons.edit_outlined,
                      tooltip: 'Edit student',
                      onPressed: () =>
                          _showStudentDialog(context, ref, existing: s),
                    ),
                    RowAction(
                      icon: Icons.delete_outline_rounded,
                      tooltip: 'Delete student',
                      danger: true,
                      onPressed: () => _confirmDelete(context, ref, s),
                    ),
                  ]),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Student s,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete Student',
      message: 'Remove ${s.fullName}? This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed) return;

    await ref.read(studentRepositoryProvider).deleteStudent(s.id);
    ref.invalidate(studentsProvider);
    if (context.mounted) AppSnackbar.success(context, 'Student deleted.');
  }

  void _showStudentDialog(
    BuildContext context,
    WidgetRef ref, {
    Student? existing,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => _StudentFormDialog(existing: existing),
    );
  }
}

class _StudentFormDialog extends ConsumerStatefulWidget {
  const _StudentFormDialog({this.existing});
  final Student? existing;

  @override
  ConsumerState<_StudentFormDialog> createState() => _StudentFormDialogState();
}

class _StudentFormDialogState extends ConsumerState<_StudentFormDialog> {
  late final _nameController =
      TextEditingController(text: widget.existing?.fullName ?? '');
  late final _rollController =
      TextEditingController(text: widget.existing?.rollNumber ?? '');
  late final _fatherNameController =
      TextEditingController(text: widget.existing?.fatherName ?? '');
  late final _guardianPhoneController =
      TextEditingController(text: widget.existing?.guardianPhone ?? '');
  String? _selectedClassId;
  String? _selectedSectionId;
  String _status = 'active';

  @override
  void initState() {
    super.initState();
    _selectedClassId = widget.existing?.classId;
    _selectedSectionId = widget.existing?.sectionId;
    _status = widget.existing?.status ?? 'active';
  }

  @override
  Widget build(BuildContext context) {
    final classesAsync = ref.watch(classesListProvider);
    final sectionsAsync = ref.watch(sectionsListProvider);
    final isEditing = widget.existing != null;

    return AlertDialog(
      title: Text(isEditing ? 'Edit Student' : 'Add Student'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              TextField(
                controller: _rollController,
                decoration: const InputDecoration(labelText: 'Roll Number'),
              ),
              const SizedBox(height: 8),
              classesAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const Text('Could not load classes'),
                data: (classes) => DropdownButtonFormField<String>(
                  initialValue: _selectedClassId,
                  decoration: const InputDecoration(labelText: 'Class'),
                  items: classes
                      .map((c) => DropdownMenuItem(
                            value: c['id'] as String,
                            child: Text(c['name'] as String),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedClassId = v),
                ),
              ),
              const SizedBox(height: 8),
              sectionsAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const Text('Could not load sections'),
                data: (sections) => DropdownButtonFormField<String>(
                  initialValue: _selectedSectionId,
                  decoration: const InputDecoration(labelText: 'Section'),
                  items: sections
                      .map((s) => DropdownMenuItem(
                            value: s['id'] as String,
                            child: Text(s['name'] as String),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedSectionId = v),
                ),
              ),
              TextField(
                controller: _fatherNameController,
                decoration: const InputDecoration(labelText: 'Father Name'),
              ),
              TextField(
                controller: _guardianPhoneController,
                decoration: const InputDecoration(labelText: 'Guardian Phone'),
              ),
              if (isEditing) ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'active', child: Text('Active')),
                    DropdownMenuItem(value: 'expelled', child: Text('Expelled')),
                    DropdownMenuItem(value: 'frozen', child: Text('Frozen')),
                    DropdownMenuItem(value: 'graduated', child: Text('Graduated')),
                  ],
                  onChanged: (v) => setState(() => _status = v ?? 'active'),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            final repo = ref.read(studentRepositoryProvider);
            final input = StudentInput(
              fullName: _nameController.text,
              rollNumber: _rollController.text,
              classId: _selectedClassId,
              sectionId: _selectedSectionId,
              fatherName: _fatherNameController.text,
              guardianPhone: _guardianPhoneController.text,
            );
            if (widget.existing != null) {
              await repo.updateStudent(
                id: widget.existing!.id,
                input: input,
                status: _status,
              );
            } else {
              await repo.addStudent(input);
            }
            ref.invalidate(studentsProvider);
            if (context.mounted) Navigator.pop(context);
          },
        child: Text(widget.existing != null ? 'Update' : 'Add'),
        ),
      ],
    );
  }
}