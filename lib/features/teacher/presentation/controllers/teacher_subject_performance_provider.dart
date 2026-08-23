/// Real, teacher-scoped performance values for the dashboard chart.
///
/// The dashboard must use recorded marks, not the optional summary percentage
/// on a Student (which is not populated by the live `students` table).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../exams/presentation/controllers/exam_providers.dart';
import '../../../exams/presentation/controllers/leaderboard_providers.dart';
import '../../../teachers/presentation/controllers/staff_providers.dart';

class TeacherSubjectPerformance {
  const TeacherSubjectPerformance({
    required this.subjectName,
    required this.averagePercent,
    required this.markCount,
  });

  final String subjectName;
  final double averagePercent;
  final int markCount;
}

/// Mean percentage for every subject assigned to one teacher. Only submitted,
/// non-null marks are included; an empty result therefore means genuinely no
/// marks have been entered yet rather than a misleading 0% bar.
final teacherSubjectPerformanceProvider = FutureProvider.autoDispose
    .family<List<TeacherSubjectPerformance>, String>((ref, staffId) async {
  // Re-run whenever Marks Entry saves a sheet.
  ref.watch(marksRevisionProvider);
  final assignments =
      await ref.watch(teacherAssignmentsProvider(staffId).future);
  if (assignments.isEmpty) return const [];

  final exams = await ref.watch(teacherClassExamsProvider(staffId).future);
  final sums = <String, double>{};
  final counts = <String, int>{};

  for (final assignment in assignments) {
    for (final exam in exams.where((exam) =>
        assignment.coversClass(exam.classId, exam.className))) {
      final subject = exam.subjects.where((subject) =>
          subject.subjectId == assignment.subjectId ||
          subject.subjectName.trim().toLowerCase() ==
              assignment.subjectName.trim().toLowerCase()).firstOrNull;
      if (subject == null || subject.maxMarks <= 0) continue;

      final marks = (await ref
              .watch(markRepositoryProvider)
              .fetchExamMarks(exam.id))
          .getOrElse((_) => const []);
      for (final mark in marks.where(
        (mark) => mark.subjectId == subject.subjectId && mark.marksObtained != null,
      )) {
        final percent = (mark.marksObtained! / subject.maxMarks * 100)
            .clamp(0.0, 100.0)
            .toDouble();
        sums[assignment.subjectName] =
            (sums[assignment.subjectName] ?? 0) + percent;
        counts[assignment.subjectName] =
            (counts[assignment.subjectName] ?? 0) + 1;
      }
    }
  }

  final values = [
    for (final entry in sums.entries)
      TeacherSubjectPerformance(
        subjectName: entry.key,
        averagePercent: entry.value / counts[entry.key]!,
        markCount: counts[entry.key]!,
      ),
  ]..sort((a, b) => a.subjectName.compareTo(b.subjectName));
  return values;
});
