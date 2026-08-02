library;

import 'package:fpdart/fpdart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:edumanage/core/error/failure.dart';
import 'package:edumanage/features/attendance/domain/entities/class_info.dart';
import 'package:edumanage/features/teachers/presentation/controllers/staff_providers.dart';
import 'package:edumanage/features/teacher/domain/entities/teacher_dashboard_summary.dart';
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

    return result.map((assignments) {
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

      return TeacherDashboardSummary(
        studentsCount: 0,
        todayAttendancePct: 0,
        pendingMarks: 0,
        pendingHomework: 0,
        classes: byClass.values.toList(),
      );
    });
  }
}