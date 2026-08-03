/// Dedicated subject-assignment screen for a teacher. The detail page remains
/// the single place to review all assignments; this page adds or edits one at
/// a time, on the shared form kit like every other create/edit screen.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../students/presentation/controllers/student_providers.dart';
import '../../domain/entities/staff.dart';
import '../../domain/entities/teacher_assignment.dart';
import '../controllers/staff_providers.dart';

class StaffSubjectAssignmentPage extends ConsumerWidget {
  const StaffSubjectAssignmentPage({
    super.key,
    required this.staff,
    this.editing,
  });

  final Staff staff;
  final TeacherAssignment? editing;

  static const _weekdays = [
    (1, 'Monday'),
    (2, 'Tuesday'),
    (3, 'Wednesday'),
    (4, 'Thursday'),
    (5, 'Friday'),
  ];

  static const _periods = [
    ('P1', 'P1 (8:00 - 8:45)'),
    ('P2', 'P2 (8:50 - 9:35)'),
    ('P3', 'P3 (9:40 - 10:25)'),
    ('P4', 'P4 (11:00 - 11:45)'),
    ('P5', 'P5 (11:50 - 12:35)'),
    ('P6', 'P6 (1:30 - 2:15)'),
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

    // Classes and subjects come from the school database when it is live, so
    // the ids written to `teacher_subject_assignments` are the real ones.
    final classes = ref.watch(classesListProvider).valueOrNull;
    final subjects = ref.watch(subjectOptionsProvider).valueOrNull;
    if (classes == null || subjects == null) {
      return Scaffold(
        backgroundColor: t.bg,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // Pre-fill from the existing row. Older rows encoded the timetable slot
    // into `classId` ("<id>|<weekday>|<period>|<room>"); the slot now has its
    // own fields, so both shapes are read here.
    final legacyParts = editing?.classId.split('|') ?? const <String>[];
    final initialClassId = editing?.classId.split('|').first;
    final initialWeekday =
        editing?.weekday ??
        (legacyParts.length >= 4 ? int.tryParse(legacyParts[1]) : null);
    final initialPeriod =
        editing?.period ?? (legacyParts.length >= 4 ? legacyParts[2] : null);
    final initialRoom =
        editing?.room ?? (legacyParts.length >= 4 ? legacyParts[3] : null);

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: AppFormView(
          title: _isEdit ? 'Edit Subject Assignment' : 'Assign Subject',
          subtitle:
              'Assign a class, subject, day, and teaching period to ${staff.fullName}.',
          icon: Icons.menu_book_rounded,
          breadcrumbs: const ['Staff', 'Staff Detail', 'Subject Assignment'],
          sectionLabel: '${staff.fullName} · ${staff.post}',
          submitLabel: _isEdit ? 'Save Assignment' : 'Add Assignment',
          successMessage: 'Subject assignment saved.',
          onCancel: close,
          onSaved: close,
          fields: [
            const SectionHeader(
              'Where & When',
              subtitle: 'The class, weekday, period, and room for this slot.',
            ),
            FieldRow([
              DropdownSpec(
                'classId',
                'Class / Section',
                required: true,
                items: [
                  for (final c in classes)
                    (c['id'] as String, c['name'] as String),
                ],
              ),
              DropdownSpec(
                'weekday',
                'Weekday',
                required: true,
                items: _weekdays,
              ),
            ]),
            FieldRow([
              DropdownSpec(
                'period',
                'Period',
                required: true,
                items: _periods,
              ),
              TextSpec(
                'room',
                'Room / Location',
                required: true,
                hintText: 'e.g. Room 101',
              ),
            ]),
            const SectionHeader(
              'What',
              subtitle: 'The subject and curriculum track.',
            ),
            FieldRow([
              DropdownSpec(
                'subject',
                'Subject',
                required: true,
                items: [
                  for (final s in subjects)
                    (s['id'] as String, s['name'] as String),
                ],
              ),
              DropdownSpec(
                'track',
                'Subject Type',
                required: true,
                items: _tracks,
              ),
            ]),
          ],
          initialValues: {
            'classId': classes.any((c) => c['id'] == initialClassId)
                ? initialClassId
                : null,
            'weekday': initialWeekday ?? 1,
            'period': initialPeriod ?? 'P1',
            'room': initialRoom ?? '',
            // Match on id, falling back to the label so rows written with the
            // old placeholder subject ids still pre-select.
            'subject': subjects
                .where(
                  (s) =>
                      s['id'] == editing?.subjectId ||
                      s['name'] == editing?.subjectName,
                )
                .firstOrNull?['id'],
            'track': editing?.curriculumType ?? CurriculumType.middle,
          },
          onSubmit: (v) async {
            final repo = ref.read(staffRepositoryProvider);
            // Editing replaces the row: the repository exposes add/remove, not
            // an update, so the old assignment is dropped first.
            final old = editing;
            if (old != null) await repo.removeAssignment(old.id);

            final classId = v['classId'] as String;
            final subjectId = v['subject'] as String;

            final result = await repo.addAssignment(
              staffId: staff.id,
              subjectId: subjectId,
              classId: classId,
              curriculumType: v['track'] as String,
              subjectName:
                  subjects.firstWhere((s) => s['id'] == subjectId)['name']
                      as String,
              className:
                  classes.firstWhere((c) => c['id'] == classId)['name']
                      as String,
              weekday: v['weekday'] as int,
              period: v['period'] as String,
              room: (v['room'] as String).trim(),
            );

            result.match((failure) => throw Exception(failure.message), (_) {
              ref.invalidate(teacherAssignmentsProvider(staff.id));
            });
          },
        ),
      ),
    );
  }
}