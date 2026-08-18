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

  /// Every day in [from]..[to] that attendance was actually taken for, with
  /// that day's roster. Days nobody was marked on are absent from the map —
  /// that is how the reports tell a school day from a holiday.
  ///
  /// The performance reports need a whole term at once. Walking the term a day
  /// at a time cost two remote queries PER school day (~220 round trips for a
  /// five-month term), which is enough to hang the app; this answers the same
  /// question in one pass.
  Future<Either<Failure, Map<DateTime, List<StudentAttendance>>>> rosterForRange({
    required String classId,
    required DateTime from,
    required DateTime to,
  });

  /// Bulk-save the whole roster's marks for a class + date (idempotent upsert).
  Future<Either<Failure, Unit>> saveAttendance({
    required String classId,
    required DateTime date,
    required List<StudentAttendance> entries,
  });
}
