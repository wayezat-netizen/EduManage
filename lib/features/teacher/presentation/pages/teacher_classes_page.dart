/// Teacher's own Classes page — lists every class the logged-in teacher is
/// assigned to, read live from Supabase via [teacherAssignmentsProvider].
/// Also serves the "My Students" nav entry, since a teacher's students are
/// just their classes' rosters grouped by class — one page, two nav paths.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../school_setup/domain/entities/school_class.dart';
import '../../../school_setup/presentation/controllers/class_providers.dart';
import '../../../school_setup/presentation/controllers/section_providers.dart';
import '../../../students/presentation/pages/class_roster_page.dart';
import '../../../teachers/domain/entities/teacher_assignment.dart';
import '../../../teachers/presentation/controllers/current_staff_provider.dart';
import '../../../teachers/presentation/controllers/staff_providers.dart';

class TeacherClassesPage extends ConsumerWidget {
  const TeacherClassesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final staffId = ref.watch(currentStaffIdProvider);

    // Heading + subtitle stay identical across loading / error / data states,
    // so every branch renders through this one shell.
    Widget shell(Widget body) => Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'My Classes',
            style: TextStyle(
              color: t.text,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Classes and subjects you currently teach.',
            style: TextStyle(color: t.gray, fontSize: 13),
          ),
          const SizedBox(height: 20),
          Expanded(child: body),
        ],
      ),
    );

    if (staffId == null) {
      return shell(
        const EmptyState(
          icon: Icons.class_outlined,
          title: 'No classes assigned',
        ),
      );
    }

    final assignmentsAsync = ref.watch(teacherAssignmentsProvider(staffId));

    return assignmentsAsync.when(
      loading: () => shell(const Center(child: CircularProgressIndicator())),
      error: (e, _) => shell(
        Center(
          child: Text(
            'Could not load your classes\n$e',
            textAlign: TextAlign.center,
            style: TextStyle(color: t.gray, fontSize: 13),
          ),
        ),
      ),
      data: (myAssignments) => shell(
        myAssignments.isEmpty
            ? const EmptyState(
                icon: Icons.class_outlined,
                title: 'No classes assigned',
              )
            : ListView(
                children: [
                  for (final a in myAssignments) _AssignmentRow(assignment: a),
                ],
              ),
      ),
    );
  }
}

class _AssignmentRow extends ConsumerWidget {
  const _AssignmentRow({required this.assignment});

  final TeacherAssignment assignment;

  void _viewRoster(BuildContext context, String classId, String className) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ClassRosterPage(classId: classId, className: className),
      ),
    );
  }

  Future<void> _editClass(
    BuildContext context,
    WidgetRef ref,
    String classId,
  ) async {
    final repo = ref.read(classRepositoryProvider);
    final classes = await repo.getClasses();
    final existing = classes.firstWhere(
      (c) => c.id == classId,
      orElse: () => SchoolClass(
        id: classId,
        sectionId: 'sec-junior',
        name: assignment.className,
        studentCount: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );

    final sections = ref.read(sectionsProvider).valueOrNull ?? const [];
    final teachers = ref.read(classTeachersProvider).valueOrNull ?? const [];

    const classTypeOptions = <String>[
      'Nursery',
      'Prep',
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
    ];
    const departmentOptions = <String>[
      'Junior',
      'Middle',
      'Board',
      'Cambridge',
    ];

    if (!context.mounted) return;

    await AppFormPage.push(
      context,
      title: 'Edit Class',
      subtitle: 'Update ${existing.name} details.',
      icon: Icons.class_rounded,
      breadcrumbs: const ['Teacher', 'Edit Class'],
      submitLabel: 'Save Changes',
      successMessage: 'Class updated.',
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
            items: [for (final d in departmentOptions) (d, d)],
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
            items: [for (final c in classTypeOptions) (c, c)],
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
        'name': existing.name,
        'sectionId': existing.sectionId,
        'classType': existing.classType,
        'teacherId': existing.teacherId,
        'totalWeekDays': existing.totalWeekDays,
        'capacity': existing.capacity?.toString() ?? '',
        'description': existing.description ?? '',
        'department': existing.department,
      },
      onSubmit: (values) async {
        final description = (values['description'] as String? ?? '').trim();
        final name = (values['name'] as String).trim();
        final sectionId = values['sectionId'] as String;
        final classType = values['classType'] as String?;
        final teacherId = values['teacherId'] as String?;
        final totalWeekDays = values['totalWeekDays'] as int?;
        final capacity = int.tryParse(values['capacity'] as String? ?? '');
        final department = values['department'] as String?;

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

        ref.invalidate(classesProvider);
        ref.invalidate(teacherAssignmentsProvider);
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final baseClassId = assignment.classId.split('|').first;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: t.royal.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(t.radiusSm),
              ),
              child: Icon(Icons.class_rounded, color: t.royal, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    assignment.className,
                    style: TextStyle(
                      color: t.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    assignment.subjectName,
                    style: TextStyle(color: t.gray, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () =>
                      _viewRoster(context, baseClassId, assignment.className),
                  icon: const Icon(Icons.visibility_outlined, size: 14),
                  label: const Text(
                    'View Class',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    foregroundColor: t.amber,
                  ),
                  onPressed: () => _editClass(context, ref, baseClassId),
                  icon: const Icon(Icons.edit_outlined, size: 14),
                  label: const Text(
                    'Edit Class',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}