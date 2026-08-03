/// Repository interface (domain layer) for staff management + teacher
/// assignments. Presentation depends on this abstraction, never on Supabase.
///
/// State-changing actions (add/edit/setStatus/assignments) are explicit,
/// named methods — never bare "GET-equivalent" links (plan §1). The UI gates
/// each behind a confirmation step; RLS enforces the admin-only write on the
/// server side.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/staff.dart';
import '../entities/teacher_assignment.dart';

abstract class StaffRepository {
  /// All staff in the school (most-recent first).
  Future<Either<Failure, List<Staff>>> fetchStaff();

  /// Create a staff record. Does NOT provision a login account — that is a
  /// privileged, multi-step Edge Function operation (plan §1).
  Future<Either<Failure, Staff>> addStaff(Staff staff);

  /// Update an existing staff record's editable fields.
  Future<Either<Failure, Staff>> updateStaff(Staff staff);

  /// Set employment status (active ↔ left). The "Transfer / mark left" action.
  Future<Either<Failure, Staff>> setStatus({
    required String staffId,
    required String status,
  });

  /// Subject/class assignments for one staff member.
  Future<Either<Failure, List<TeacherAssignment>>> fetchAssignments(
    String staffId,
  );

  /// Assign a subject + class (+ optional curriculum track) to a teacher.
  ///
  /// [subjectName] / [className] are the denormalized display labels stored
  /// alongside the ids — `teacher_subject_assignments` carries them as real
  /// columns because it has no FK to `subjects` / `sections` to join through.
  /// [weekday] (1 = Monday), [period] and [room] are the optional timetable
  /// slot for the assignment.
  Future<Either<Failure, TeacherAssignment>> addAssignment({
    required String staffId,
    required String subjectId,
    required String classId,
    String? curriculumType,
    String? subjectName,
    String? className,
    int? weekday,
    String? period,
    String? room,
  });

  /// Remove an assignment.
  Future<Either<Failure, Unit>> removeAssignment(String assignmentId);
}
