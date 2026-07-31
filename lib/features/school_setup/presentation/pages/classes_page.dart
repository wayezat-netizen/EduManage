import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/school_class.dart';
import '../controllers/class_providers.dart';
import '../controllers/section_providers.dart';

const _classTypeOptions = <String>[
  'ECE I',
  'ECE II',
  'ECE III',
  'Class 1',
  'Class 2',
  'Class 3',
  'Class 4',
  'Class 5',
  'Class 6',
  'Class 7',
  'Class 8',
  'Class 9',
  'Class 10',
  'Class 11',
  'Class 12',
];

const _departmentOptions = <String>['Junior', 'Middle', 'Board', 'Cambridge'];

/// Classes — every teaching group in the school, each owned by a section and
/// (optionally) a class teacher.
class ClassesPage extends ConsumerStatefulWidget {
  const ClassesPage({super.key});

  @override
  ConsumerState<ClassesPage> createState() => _ClassesPageState();
}

class _ClassesPageState extends ConsumerState<ClassesPage> {
  String _query = '';
  String? _sectionId;
  String? _department;

  @override
  Widget build(BuildContext context) {
    final classesAsync = ref.watch(classesProvider);
    final sections = ref.watch(sectionsProvider).valueOrNull ?? const [];

    String sectionName(String id) {
      for (final s in sections) {
        if (s.id == id) return s.name;
      }
      return '';
    }

    return PageScaffold(
      title: 'Classes',
      subtitle: 'Every class in the school, organised under its section.',
      icon: Icons.class_rounded,
      action: FilledButton.icon(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Add Class'),
      ),
      child: AsyncView<List<SchoolClass>>(
        value: classesAsync,
        refresh: classesProvider,
        emptyIcon: Icons.class_outlined,
        emptyTitle: 'No classes yet',
        emptyMessage:
            'Add your first class to start assigning students, subjects and '
            'timetables.',
        builder: (rows) {
          final filtered = rows.where((c) {
            final haystack = [
              c.name,
              sectionName(c.sectionId),
              c.classType ?? '',
              c.department ?? '',
              c.teacherName ?? '',
            ].join(' ').toLowerCase();
            if (!haystack.contains(_query)) return false;
            if (_sectionId != null && c.sectionId != _sectionId) return false;
            if (_department != null && c.department != _department) return false;
            return true;
          }).toList();

          // Reusable controls so the toolbar can arrange them per screen size.
          final searchField = AppSearchField(
            hintText: 'Search classes, teachers, sections…',
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
          );
          final sectionDropdown = sections.isEmpty
              ? null
              : AppFilterDropdown<String>(
                  label: 'Section',
                  value: _sectionId,
                  allLabel: 'All sections',
                  items: [for (final s in sections) (s.id, s.name)],
                  onChanged: (v) => setState(() => _sectionId = v),
                );
          final departmentDropdown = AppFilterDropdown<String>(
            label: 'Department',
            value: _department,
            allLabel: 'All departments',
            items: [for (final d in _departmentOptions) (d, d)],
            onChanged: (v) => setState(() => _department = v),
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _summary(rows),
              const SizedBox(height: 24),
              AppDataTable<SchoolClass>(
                rows: filtered,
                rowsPerPage: 12,
                initialSortColumn: 0,
                emptyIcon: Icons.filter_alt_off_rounded,
                emptyTitle: 'No matching classes',
                emptyMessage:
                    'No class matches your search or filters. Try clearing '
                    'them to see everything.',
                header: AppToolbar(
                  // Everything lives in the left-aligned `search` slot so the
                  // controls start from the left with no empty gap.
                  search: LayoutBuilder(
                    builder: (context, constraints) {
                      const gap = 12.0;
                      // Wide enough to fit search + both dropdowns on one line.
                      final isWide = constraints.maxWidth >= 640;

                      if (isWide) {
                        // Wide: single left-aligned row of fixed-width controls.
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SizedBox(width: 320, child: searchField),
                            if (sectionDropdown != null)
                              SizedBox(width: 170, child: sectionDropdown),
                            SizedBox(width: 170, child: departmentDropdown),
                          ],
                        );
                      }

                      // Small: full-width search, then the two dropdowns share
                      // a single line below via Expanded.
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          searchField,
                          const SizedBox(height: gap),
                          Row(
                            children: [
                              if (sectionDropdown != null) ...[
                                Expanded(child: sectionDropdown),
                                const SizedBox(width: gap),
                              ],
                              Expanded(child: departmentDropdown),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
                columns: [
                  AppColumn(
                    label: 'Class',
                    sortBy: (c) => c.name.toLowerCase(),
                    cell: (c) => NameCell(
                      c.name,
                      subtitle: c.description,
                      icon: Icons.class_rounded,
                    ),
                  ),
                  AppColumn(
                    label: 'Section',
                    sortBy: (c) => sectionName(c.sectionId).toLowerCase(),
                    cell: (c) => ValueCell(sectionName(c.sectionId)),
                  ),
                  AppColumn(
                    label: 'Department',
                    sortBy: (c) => c.department ?? '',
                    cell: (c) => ValueCell(c.department),
                  ),
                  AppColumn(
                    label: 'Class Type',
                    sortBy: (c) => c.classType ?? '',
                    cell: (c) => ValueCell(c.classType),
                  ),
                  AppColumn(
                    label: 'Teacher',
                    sortBy: (c) => c.teacherName ?? '',
                    cell: (c) => ValueCell(c.teacherName),
                  ),
                  AppColumn(
                    label: 'Capacity',
                    numeric: true,
                    sortBy: (c) => c.capacity ?? 0,
                    cell: (c) => c.capacity == null
                        ? const ValueCell(null)
                        : CountCell(c.capacity!),
                  ),
                  AppColumn(
                    label: 'Created',
                    sortBy: (c) => c.createdAt,
                    cell: (c) => DateCell(c.createdAt),
                  ),
                  AppColumn(
                    label: 'Status',
                    sortBy: (c) => c.status,
                    cell: (c) => StatusBadge.forStatus(c.status),
                  ),
                  AppColumn(
                    label: 'Actions',
                    cell: (c) => RowActions([
                      RowAction(
                        icon: Icons.edit_outlined,
                        tooltip: 'Edit class',
                        onPressed: () => _openForm(existing: c),
                      ),
                      RowAction(
                        icon: c.isLocked
                            ? Icons.lock_open_rounded
                            : Icons.lock_outline_rounded,
                        tooltip: c.isLocked ? 'Unlock class' : 'Lock class',
                        onPressed: () => _toggleLock(c),
                      ),
                      RowAction(
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'Delete class',
                        danger: true,
                        onPressed: () => _confirmDelete(c),
                      ),
                    ]),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _summary(List<SchoolClass> rows) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final active = rows.where((c) => !c.isLocked).length;
    final seats = rows.fold<int>(0, (sum, c) => sum + (c.capacity ?? 0));
    final withTeacher = rows.where((c) => c.teacherId != null).length;

    final cards = <Widget>[
      StatCard(
        label: 'Total Classes',
        value: '${rows.length}',
        icon: Icons.class_rounded,
        caption: 'Across all sections',
      ),
      StatCard(
        label: 'Active',
        value: '$active',
        icon: Icons.check_circle_outline_rounded,
        tint: t.green,
        caption: '${rows.length - active} locked',
      ),
      StatCard(
        label: 'Class Teachers',
        value: '$withTeacher',
        icon: Icons.person_outline_rounded,
        tint: t.violet,
        caption: '${rows.length - withTeacher} unassigned',
      ),
      StatCard(
        label: 'Total Seats',
        value: '$seats',
        icon: Icons.event_seat_outlined,
        tint: t.amber,
        caption: 'Combined class capacity',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final width = constraints.maxWidth;

        // 4 across on wide screens, otherwise 2 per row.
        final columns = width >= 900 ? 4 : 2;

        // Subtract the gaps between columns, then divide.
        // Small epsilon avoids rounding overflow that can push a card down a row.
        final itemWidth = ((width - gap * (columns - 1)) / columns) - 0.01;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final card in cards)
              SizedBox(width: itemWidth, child: card),
          ],
        );
      },
    );
  }

  /// Add/edit runs as a full page, not a modal — the "forms as pages"
  /// convention for every admin create/edit flow.
  Future<void> _openForm({SchoolClass? existing}) async {
    final editing = existing != null;
    final sections = ref.read(sectionsProvider).valueOrNull ?? const [];
    final teachers = ref.read(classTeachersProvider).valueOrNull ?? const [];

    await AppFormPage.push(
      context,
      title: editing ? 'Edit Class' : 'Add Class',
      subtitle: editing
          ? 'Update ${existing.name} and its assignments.'
          : 'Create a class and place it under a section.',
      icon: Icons.class_rounded,
      submitLabel: editing ? 'Save Changes' : 'Create Class',
      successMessage: editing ? 'Class updated.' : 'Class added.',
      fields: [
        const SectionHeader(
          'Class identity',
          subtitle: 'How this class appears across the school.',
        ),
        const TextSpec(
          'name',
          'Class Name',
          required: true,
          hintText: 'e.g. Class 5 — Blue',
        ),
        FieldRow([
          DropdownSpec(
            'sectionId',
            'Section',
            required: true,
            items: [for (final s in sections) (s.id, s.name)],
          ),
          DropdownSpec(
            'department',
            'Department',
            required: true,
            items: [for (final d in _departmentOptions) (d, d)],
          ),
        ]),
        const SectionHeader(
          'Academic setup',
          subtitle: 'Who teaches it and how big it can get.',
        ),
        FieldRow([
          DropdownSpec(
            'classType',
            'Class Type',
            required: true,
            items: [for (final c in _classTypeOptions) (c, c)],
          ),
          DropdownSpec(
            'teacherId',
            'Class Teacher',
            required: true,
            items: [
              for (final row in teachers)
                (row['id'] as String, row['full_name'] as String),
            ],
          ),
        ]),
        FieldRow([
          DropdownSpec(
            'totalWeekDays',
            'Total Week Days',
            required: true,
            items: [for (var d = 1; d <= 7; d++) (d, '$d')],
          ),
          TextSpec(
            'capacity',
            'Class Capacity',
            keyboardType: TextInputType.number,
            hintText: 'e.g. 40',
            validator: (text) {
              if (text.trim().isEmpty) return null;
              final n = int.tryParse(text);
              return (n == null || n <= 0) ? 'Enter a valid number' : null;
            },
          ),
        ]),
        const TextSpec(
          'description',
          'Description',
          maxLines: 3,
          hintText: 'Optional notes about this class.',
        ),
      ],
      initialValues: {
        'name': existing?.name ?? '',
        'sectionId': existing?.sectionId,
        'classType': existing?.classType,
        'teacherId': existing?.teacherId,
        'totalWeekDays': existing?.totalWeekDays,
        'capacity': existing?.capacity?.toString() ?? '',
        'description': existing?.description ?? '',
        'department': existing?.department,
      },
      onSubmit: (v) => _save(existing, v),
    );
  }

  Future<void> _save(SchoolClass? existing, Map<String, dynamic> v) async {
    final repo = ref.read(classRepositoryProvider);
    final description = (v['description'] as String? ?? '').trim();
    final name = (v['name'] as String).trim();
    final sectionId = v['sectionId'] as String;
    final classType = v['classType'] as String?;
    final teacherId = v['teacherId'] as String?;
    final totalWeekDays = v['totalWeekDays'] as int?;
    final capacity = int.tryParse(v['capacity'] as String? ?? '');
    final department = v['department'] as String?;

    if (existing != null) {
      await repo.updateClass(
        id: existing.id,
        name: name,
        sectionId: sectionId,
        classType: classType,
        teacherId: teacherId,
        totalWeekDays: totalWeekDays,
        capacity: capacity,
        description: description.isEmpty ? null : description,
        department: department,
      );
    } else {
      await repo.addClass(
        name: name,
        sectionId: sectionId,
        classType: classType,
        teacherId: teacherId,
        totalWeekDays: totalWeekDays,
        capacity: capacity,
        description: description.isEmpty ? null : description,
        department: department,
      );
    }
    ref.invalidate(classesProvider);
  }

  Future<void> _toggleLock(SchoolClass c) async {
    try {
      await ref
          .read(classRepositoryProvider)
          .updateClass(
            id: c.id,
            name: c.name,
            sectionId: c.sectionId,
            classType: c.classType,
            teacherId: c.teacherId,
            totalWeekDays: c.totalWeekDays,
            capacity: c.capacity,
            description: c.description,
            department: c.department,
            status: c.isLocked ? 'active' : 'locked',
          );
      ref.invalidate(classesProvider);
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'Could not update class: $e');
    }
  }

  Future<void> _confirmDelete(SchoolClass c) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete Class',
      message: 'Remove "${c.name}"? This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed) return;

    try {
      await ref.read(classRepositoryProvider).deleteClass(c.id);
      ref.invalidate(classesProvider);
      if (mounted) AppSnackbar.success(context, 'Class deleted.');
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'Could not delete class: $e');
    }
  }
}