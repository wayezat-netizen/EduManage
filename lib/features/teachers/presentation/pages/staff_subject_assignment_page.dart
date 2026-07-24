/// Dedicated subject-assignment screen for a teacher. The detail page remains
/// the single place to review all assignments; this page adds or edits one at
/// a time, on the shared form kit like every other create/edit screen.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../attendance/data/repositories/mock/mock_attendance_data.dart';
import '../../domain/entities/staff.dart';
import '../../domain/entities/teacher_assignment.dart';
import '../../data/repositories/mock/in_memory_staff_repository.dart';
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

  static const _subjects = [
    'English',
    'Mathematics',
    'Physics',
    'Chemistry',
    'Biology',
    'Computer Science',
    'Urdu',
  ];

  static const _subjectMap = {
    'English': 'subj-eng',
    'Mathematics': 'subj-math',
    'Physics': 'subj-phy',
    'Chemistry': 'subj-chem',
    'Biology': 'subj-bio',
    'Computer Science': 'subj-cs',
    'Urdu': 'subj-urdu',
  };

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

    // Parse existing assignment for pre-filling
    final initialClassId = editing?.classId.split('|').first;
    int? initialWeekday;
    String? initialPeriod;
    String? initialRoom;

    if (editing != null) {
      final parts = editing!.classId.split('|');
      if (parts.length >= 4) {
        initialWeekday = int.tryParse(parts[1]);
        initialPeriod = parts[2];
        initialRoom = parts[3];
      }
    }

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
                items: [for (final c in seedClasses) (c.id, c.name)],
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
                items: [for (final s in _subjects) (s, s)],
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
            'classId': initialClassId,
            'weekday': initialWeekday ?? 1,
            'period': initialPeriod ?? 'P1',
            'room': initialRoom ?? '',
            'subject': _subjects.contains(editing?.subjectName)
                ? editing!.subjectName
                : null,
            'track': editing?.curriculumType ?? CurriculumType.middle,
          },
          onSubmit: (v) async {
            final repo = ref.read(staffRepositoryProvider);
            // Editing replaces the row: the repository exposes add/remove, not
            // an update, so the old assignment is dropped first.
            final old = editing;
            if (old != null) await repo.removeAssignment(old.id);

            final selectedClassId = v['classId'] as String;
            final selectedClass = seedClasses.firstWhere((c) => c.id == selectedClassId);
            final weekday = v['weekday'] as int;
            final weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
            final weekdayName = weekdayNames[weekday - 1];
            final period = v['period'] as String;
            final room = v['room'] as String;

            // Serialize into structured classId: cls-9a|1|P1|Room 101
            final classIdStr = '$selectedClassId|$weekday|$period|$room';
            final classNameStr = '${selectedClass.name} ($weekdayName $period · $room)';

            final subjectName = v['subject'] as String;
            final subjectId = _subjectMap[subjectName] ?? subjectName;

            final result = await repo.addAssignment(
              staffId: staff.id,
              subjectId: subjectId,
              classId: classIdStr,
              curriculumType: v['track'] as String,
            );
            
            // To ensure the created assignment carries the clean human-readable classNameStr in-memory:
            // The repository's mock implementation creates TeacherAssignment with classId and className
            // equal to what is passed to classId. We want to update it if we are in mock mode.
            result.match(
              (failure) => throw Exception(failure.message),
              (asg) {
                // If it's a mock repository, we can override its className in the in-memory array
                // (though for the UI, asg.className being same as classId is also okay, but a clean name is better).
                if (repo is InMemoryStaffRepository) {
                  final assignments = repo.fetchAssignments(staff.id);
                  assignments.then((r) {
                    r.match((_) {}, (list) {
                      final idx = list.indexWhere((a) => a.id == asg.id);
                      if (idx != -1) {
                        list[idx] = asg.copyWith(
                          className: classNameStr,
                          subjectName: subjectName,
                        );
                      }
                    });
                  });
                }
                ref.invalidate(teacherAssignmentsProvider(staff.id));
              },
            );
          },
        ),
      ),
    );
  }
}