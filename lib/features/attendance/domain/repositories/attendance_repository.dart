/// Repository interface (domain layer) for attendance. The SHARED contract:
/// the Teacher module writes through it, and the Student module (Ayesha) reads
/// its own rows through the same table + RLS (build_plan §4A). Presentation
/// depends on this abstraction, never on Supabase directly.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/class_info.dart';
import '../entities/student_attendance.dart';

abstract class AttendanceRepository {
  /// Classes the current teacher is allowed to mark (RLS-scoped to their
  /// assigned classes on the backend).
  Future<Either<Failure, List<ClassInfo>>> teacherClasses();

  /// The roster for a class on a given day, pre-populated with any marks
  /// already saved for that date (defaulting to "present" when none exist).
  Future<Either<Failure, List<StudentAttendance>>> rosterForClass({
    required String classId,
    required DateTime date,
  });

  /// Bulk-save the whole roster's marks for a class + date (idempotent upsert).
  Future<Either<Failure, Unit>> saveAttendance({
    required String classId,
    required DateTime date,
    required List<StudentAttendance> entries,
  });
}
