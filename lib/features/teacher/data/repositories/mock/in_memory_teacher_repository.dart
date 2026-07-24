/// Phase-1 in-memory [TeacherRepository] — dashboard data derived from the
/// real seedAssignments()/seedClasses(), scoped to whichever teacher is
/// logged in (staffId). Swapped for a Supabase-backed impl in Phase 2.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../../attendance/data/repositories/mock/mock_attendance_data.dart';
import '../../../../attendance/domain/entities/class_info.dart';
import '../../../../teachers/data/repositories/mock/mock_staff_data.dart';
import '../../../domain/entities/teacher_dashboard_summary.dart';
import '../../../domain/repositories/teacher_repository.dart';

class InMemoryTeacherRepository implements TeacherRepository {
  @override
  Future<Either<Failure, TeacherDashboardSummary>> dashboard({
    String? staffId,
  }) async {
    // No logged-in teacher resolved -- empty dashboard rather than
    // showing someone else's data.
    if (staffId == null) {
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

    final myAssignments = seedAssignments()
        .where((a) => a.staffId == staffId)
        .toList();

    // De-dupe in case a teacher has two subjects in the same class --
    // the dashboard card is one row per class, not per assignment.
    // Parse the base classId (e.g. "cls-9a" from "cls-9a|1|P1|Room 101").
    final classIds = {
      for (final a in myAssignments) a.classId.split('|').first
    };

    final classes = seedClasses
        .where((c) => classIds.contains(c.id))
        .toList();

    // Customize counts dynamically depending on which teacher is logged in.
    // Ahmed Raza (staff-1) gets the exact values from the visual reference.
    final double attendancePct;
    final int pendingMarks;
    final int pendingHomework;

    switch (staffId) {
      case 'staff-1': // Ahmed Raza
        attendancePct = 0.67;
        pendingMarks = 8;
        pendingHomework = 3;
        break;
      case 'staff-5': // Ayesha Khan
        attendancePct = 0.92;
        pendingMarks = 4;
        pendingHomework = 2;
        break;
      case 'staff-6': // Wayez Ahmad
        attendancePct = 0.85;
        pendingMarks = 2;
        pendingHomework = 1;
        break;
      case 'staff-7': // Hafsa Eman
        attendancePct = 1.00;
        pendingMarks = 0;
        pendingHomework = 0;
        break;
      default:
        attendancePct = 0.90;
        pendingMarks = 3;
        pendingHomework = 1;
    }

    // Dynamic students count (with custom override matching the mockup of 6 + 2 for staff-1)
    int students = 0;
    final modifiedClasses = <ClassInfo>[];
    for (final c in classes) {
      int count = c.studentCount;
      if (staffId == 'staff-1') {
        if (c.id == 'cls-9a') count = 6;
        if (c.id == 'cls-10a') count = 2;
      }
      students += count;
      modifiedClasses.add(c.copyWith(studentCount: count));
    }

    return Right(
      TeacherDashboardSummary(
        studentsCount: students,
        todayAttendancePct: attendancePct,
        pendingMarks: pendingMarks,
        pendingHomework: pendingHomework,
        classes: modifiedClasses,
      ),
    );
  }
}