/// Read providers powering the "Top Students" leaderboard: a teacher-facing
/// version (scoped to the classes that teacher is assigned to, with an
/// exam picker) and an admin-facing school-wide glance (top scorers across
/// each class's most recent exam).
///
/// Pure read-wiring — reuses the existing [examResultsProvider] aggregation
/// and [ExamRepository] / [MarkRepository]. No new entities or repositories.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../attendance/presentation/controllers/attendance_providers.dart';
import '../../../teachers/presentation/controllers/staff_providers.dart';
import '../../domain/entities/exam.dart';
import '../../domain/entities/exam_result.dart';
import 'exam_providers.dart';

/// One ranked row in a leaderboard — a student's exam result plus their
/// class label (useful once results from different classes are merged, as
/// in [schoolTopStudentsProvider]).
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.result,
    required this.className,
  });

  final int rank;
  final StudentExamResult result;
  final String className;
}

/// The curriculum each class belongs to, keyed by class id.
///
/// Resolved from the school's live sections — the same list Mark Attendance
/// offers, scoped to what the signed-in role may see. It used to read the
/// offline `seedClasses` constant, so a live class resolved to no curriculum
/// and its exams were never fetched at all.
final _curriculumByClassProvider =
    FutureProvider.autoDispose<Map<String, String>>((ref) async {
  final classes = await ref.watch(teacherClassesProvider.future);
  return {for (final c in classes) c.id: c.curriculumType};
});

/// All exams for the classes assigned to [staffId], across whichever
/// curricula those classes belong to. Powers the teacher dashboard's
/// exam-picker dropdown.
final teacherClassExamsProvider = FutureProvider.autoDispose
    .family<List<Exam>, String>((ref, staffId) async {
  final assignments =
      await ref.watch(teacherAssignmentsProvider(staffId).future);
  final classIds = assignments.map((a) => a.classId).toSet();
  if (classIds.isEmpty) return const [];

  // The assignment row carries the curriculum it was made under; the section
  // catalogue answers for the rest.
  final byClass = await ref.watch(_curriculumByClassProvider.future);
  final curriculumTypes = <String>{
    for (final a in assignments)
      ?(a.curriculumType ?? byClass[a.classId]),
  };

  final examRepo = ref.watch(examRepositoryProvider);
  final allExams = <Exam>[];
  for (final curriculum in curriculumTypes) {
    final result = await examRepo.fetchExams(curriculum);
    allExams.addAll(result.getOrElse((_) => const []));
  }

  return allExams.where((e) => classIds.contains(e.classId)).toList();
});

/// Top-ranked students (by percentage, highest first) for a single [exam],
/// computed from the shared results aggregation.
final examLeaderboardProvider = FutureProvider.autoDispose
    .family<List<LeaderboardEntry>, Exam>((ref, exam) async {
  final results = await ref.watch(examResultsProvider(exam).future);
  final sorted = [...results]
    ..sort((a, b) => b.percentage.compareTo(a.percentage));
  return [
    for (var i = 0; i < sorted.length; i++)
      LeaderboardEntry(
        rank: i + 1,
        result: sorted[i],
        className: exam.className,
      ),
  ];
});

/// School-wide leaderboard for the Admin dashboard glance card: takes the
/// most recently-seen exam for every class (across every curriculum) and
/// merges their results into one ranked list, capped at 20 rows (the card
/// itself only displays the top few).
final schoolTopStudentsProvider =
    FutureProvider.autoDispose<List<LeaderboardEntry>>((ref) async {
  final examRepo = ref.watch(examRepositoryProvider);
  final curriculumTypes =
      (await ref.watch(_curriculumByClassProvider.future)).values.toSet();

  // Keep the last exam seen per class (repository order) as a "most
  // recent" stand-in — the Exam entity has no created-date field to sort by.
  final examsByClass = <String, Exam>{};
  for (final curriculum in curriculumTypes) {
    final result = await examRepo.fetchExams(curriculum);
    for (final e in result.getOrElse((_) => const [])) {
      examsByClass[e.classId] = e;
    }
  }

  final allResults = <StudentExamResult>[];
  final classNameByStudentId = <String, String>{};
  for (final exam in examsByClass.values) {
    final results = await ref.watch(examResultsProvider(exam).future);
    for (final r in results) {
      allResults.add(r);
      classNameByStudentId[r.studentId] = exam.className;
    }
  }

  final sorted = [...allResults]
    ..sort((a, b) => b.percentage.compareTo(a.percentage));

  return [
    for (var i = 0; i < sorted.length && i < 20; i++)
      LeaderboardEntry(
        rank: i + 1,
        result: sorted[i],
        className: classNameByStudentId[sorted[i].studentId] ?? '',
      ),
  ];
});