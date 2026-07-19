/// Dedicated subject-assignment screen for a teacher. The detail page remains
/// the single place to review all assignments; this page adds or edits one at
/// a time, on the shared form kit like every other create/edit screen.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/staff.dart';
import '../../domain/entities/teacher_assignment.dart';
import '../controllers/staff_providers.dart';

final teacherAssignmentsProvider = FutureProvider.autoDispose
    .family<List<TeacherAssignment>, String>((ref, staffId) async {
      final result = await ref
          .watch(staffRepositoryProvider)
          .fetchAssignments(staffId);
      return result.getOrElse((failure) => throw failure);
    });

class StaffSubjectAssignmentPage extends ConsumerWidget {
  const StaffSubjectAssignmentPage({
    super.key,
    required this.staff,
    this.editing,
  });

  final Staff staff;
  final TeacherAssignment? editing;

  static const _sections = [
    'SSC Section',
    'Middle Section',
    'Primary Section',
    'Cambridge Section',
  ];
  static const _classes = [
    'Grade 6',
    'Grade 7',
    'Grade 8',
    'Grade 9',
    'Grade 10',
    'O Level 1',
    'O Level 2',
  ];
  static const _subjects = [
    'English',
    'Mathematics',
    'Physics',
    'Chemistry',
    'Biology',
    'Computer Science',
    'Urdu',
  ];
  static const _periods = [
    'Period 1',
    'Period 2',
    'Period 3',
    'Period 4',
    'Period 5',
    'Period 6',
    'Period 7',
  ];
  static const _tracks = [
    (CurriculumType.middle, 'School'),
    (CurriculumType.cambridge, 'Cambridge'),
    (CurriculumType.board, 'Board'),
  ];

  bool get _isEdit => editing != null;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    void close() => Navigator.of(context).maybePop();

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: AppFormView(
          title: _isEdit ? 'Edit Subject Assignment' : 'Assign Subject',
          subtitle:
              'Assign a class, subject and teaching period to ${staff.fullName}.',
          icon: Icons.menu_book_rounded,
          breadcrumbs: const ['Staff', 'Staff Detail', 'Subject Assignment'],
          sectionLabel: '${staff.fullName} · ${staff.post}',
          submitLabel: _isEdit ? 'Save Assignment' : 'Add Assignment',
          successMessage: 'Subject assignment saved.',
          onCancel: close,
          onSaved: close,
          fields: [
            const SectionHeader(
              'Where',
              subtitle: 'The section and class this assignment covers.',
            ),
            FieldRow([
              DropdownSpec(
                'section',
                'Class Section Name',
                required: true,
                items: [for (final s in _sections) (s, s)],
              ),
              DropdownSpec(
                'className',
                'Class',
                required: true,
                items: [for (final c in _classes) (c, c)],
              ),
            ]),
            const SectionHeader(
              'What',
              subtitle: 'The subject, its curriculum track and the period.',
            ),
            FieldRow([
              DropdownSpec(
                'subject',
                'Subject',
                required: true,
                items: [for (final s in _subjects) (s, s)],
              ),
              DropdownSpec(
                'period',
                'Period',
                required: true,
                items: [for (final p in _periods) (p, p)],
              ),
            ]),
            DropdownSpec(
              'track',
              'Subject Type',
              required: true,
              items: _tracks,
            ),
          ],
          initialValues: {
            'section': null,
            'className': null,
            // Only prefill when the stored subject is one this form offers —
            // otherwise the dropdown would hold a value it can't display.
            'subject': _subjects.contains(editing?.subjectName)
                ? editing!.subjectName
                : null,
            'period': null,
            'track': editing?.curriculumType ?? CurriculumType.middle,
          },
          onSubmit: (v) async {
            final repo = ref.read(staffRepositoryProvider);
            // Editing replaces the row: the repository exposes add/remove, not
            // an update, so the old assignment is dropped first.
            final old = editing;
            if (old != null) await repo.removeAssignment(old.id);

            final result = await repo.addAssignment(
              staffId: staff.id,
              subjectId: v['subject'] as String,
              classId:
                  '${v['section']} · ${v['className']} · ${v['period']}',
              curriculumType: v['track'] as String,
            );
            result.match(
              (failure) => throw Exception(failure.message),
              (_) => ref.invalidate(teacherAssignmentsProvider(staff.id)),
            );
          },
        ),
      ),
    );
  }
}
