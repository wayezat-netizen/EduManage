/// Phase-1 in-memory [TeacherRepository] — canned dashboard data, no backend.
/// The class list mirrors the attendance seed so the two teacher screens tell a
/// consistent story. Swapped for a Supabase-backed impl in Phase 2.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../../attendance/data/repositories/mock/mock_attendance_data.dart';
import '../../../domain/entities/teacher_dashboard_summary.dart';
import '../../../domain/repositories/teacher_repository.dart';

class InMemoryTeacherRepository implements TeacherRepository {
  @override
  Future<Either<Failure, TeacherDashboardSummary>> dashboard() async {
    final classes = seedClasses;
    final students =
        classes.fold<int>(0, (sum, c) => sum + c.studentCount);
    return Right(
      TeacherDashboardSummary(
        studentsCount: students,
        todayAttendancePct: 0.92,
        pendingMarks: 2,
        pendingHomework: 1,
        classes: classes,
      ),
    );
  }
}
