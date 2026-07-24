/// In-memory homework list for the signed-in teacher, seeded from their
/// subject/class assignments. Supports edit + toggle-done for the Dashboard
/// timeline. Phase 2: swap the seed step for a real homework repository once
/// one exists — nothing else in presentation would change.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../teachers/domain/entities/teacher_assignment.dart';
import '../../../teachers/presentation/controllers/current_staff_provider.dart';
import '../../../teachers/presentation/controllers/staff_providers.dart';
import '../../domain/entities/teacher_homework_item.dart';

class TeacherHomeworkController
    extends AsyncNotifier<List<TeacherHomeworkItem>> {
  @override
  Future<List<TeacherHomeworkItem>> build() async {
    final staffId = ref.watch(currentStaffIdProvider);
    if (staffId == null) return [];

    final result = await ref
        .watch(staffRepositoryProvider)
        .fetchAssignments(staffId);
    final assignments = result.fold(
      (failure) => <TeacherAssignment>[],
      (list) => list,
    );

    final now = DateTime.now();
    return [
      for (var i = 0; i < assignments.length; i++)
        TeacherHomeworkItem(
          id: 'hw-${assignments[i].id}',
          classId: assignments[i].classId,
          className: assignments[i].className,
          subjectName: assignments[i].subjectName,
          title: '${assignments[i].subjectName} — Exercise ${i + 1}',
          dueDate: now.add(Duration(days: i + 1)),
          dueTime: '${9 + i}:00 AM',
          done: false,
        ),
    ];
  }

  void toggleDone(String id) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData([
      for (final h in current)
        if (h.id == id) h.copyWith(done: !h.done) else h,
    ]);
  }

  void edit(String id, {String? title, DateTime? dueDate, String? dueTime}) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData([
      for (final h in current)
        if (h.id == id)
          h.copyWith(title: title, dueDate: dueDate, dueTime: dueTime)
        else
          h,
    ]);
  }
}

final teacherHomeworkControllerProvider =
    AsyncNotifierProvider<TeacherHomeworkController, List<TeacherHomeworkItem>>(
      TeacherHomeworkController.new,
    );