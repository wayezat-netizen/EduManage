library;

import 'package:fpdart/fpdart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:edumanage/core/error/failure.dart';
import 'package:edumanage/features/attendance/domain/entities/class_info.dart';
import 'package:edumanage/features/teachers/presentation/controllers/staff_providers.dart';
import 'package:edumanage/features/teacher/domain/entities/teacher_dashboard_summary.dart';
import 'package:edumanage/features/exams/presentation/controllers/exam_providers.dart';
import 'package:edumanage/features/exams/presentation/controllers/leaderboard_providers.dart';
import 'package:edumanage/features/teacher/domain/repositories/teacher_repository.dart';

class SupabaseTeacherRepository implements TeacherRepository {
  SupabaseTeacherRepository(this._ref);

  final Ref _ref;

  @override
  Future<Either<Failure, TeacherDashboardSummary>> dashboard({
    String? staffId,
  }) async {
    if (staffId == null || staffId.isEmpty) {
      return const Right(
        TeacherDashboardSummary(
          studentsCount: 0,
          todayAttendancePct: 0,
          pendingMarks: 0,
          pendingHomework: 0,
          classes: [],
        ),
      );
    }

    final result =
        await _ref.read(staffRepositoryProvider).fetchAssignments(staffId);
    if (result.isLeft()) {
      return result.map(
        (_) => const TeacherDashboardSummary(
          studentsCount: 0,
          todayAttendancePct: 0,
          pendingMarks: 0,
          pendingHomework: 0,
          classes: [],
        ),
      );
    }

    final assignments = result.getOrElse((_) => const []);
    final byClass = <String, ClassInfo>{};
    for (final a in assignments) {
      byClass.putIfAbsent(
        a.classId,
        () => ClassInfo(
          id: a.classId,
          name: a.className,
          studentCount: 0,
          curriculumType: a.curriculumType ?? 'junior',
        ),
      );
    }

    return Right(
      TeacherDashboardSummary(
        studentsCount: 0,
        todayAttendancePct: 0,
        pendingMarks: await _pendingMarks(staffId),
        pendingHomework: 0,
        classes: byClass.values.toList(),
      ),
    );
  }

  /// Exams on this teacher's classes that still have no marks recorded.
  ///
  /// The tile reported a hardcoded 0, so "Pending Marks" was permanently clear
  /// no matter how many exams were waiting to be entered — the one number on
  /// the dashboard that is meant to prompt an action.
  Future<int> _pendingMarks(String staffId) async {
    try {
      final exams = await _ref.read(teacherClassExamsProvider(staffId).future);
      if (exams.isEmpty) return 0;
      final markRepo = _ref.read(markRepositoryProvider);
      var pending = 0;
      for (final exam in exams) {
        final marks = (await markRepo.fetchExamMarks(exam.id)).getOrElse(
          (_) => const [],
        );
        // An exam counts as pending until at least one real mark is on file.
        if (!marks.any((m) => m.marksObtained != null)) pending++;
      }
      return pending;
    } catch (_) {
      // The exam module being unreachable must not take the dashboard down.
      return 0;
    }
  }
}