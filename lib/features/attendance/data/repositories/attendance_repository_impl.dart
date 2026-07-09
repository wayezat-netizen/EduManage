/// Concrete [AttendanceRepository] backed by Supabase.
///
/// NOTE: Phase-2 (real backend) implementation. Phase 1 wires the in-memory
/// [InMemoryAttendanceRepository] instead (see `attendance_providers.dart`).
/// `teacherClasses` and `rosterForClass` need joins onto `students` /
/// `class_sections` (Ayesha's 0002 migration), so they are wired in Phase 2;
/// `saveAttendance` is a straight idempotent upsert and is implemented here.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/class_info.dart';
import '../../domain/entities/student_attendance.dart';
import '../../domain/repositories/attendance_repository.dart';
import '../datasources/attendance_remote_data_source.dart';

class AttendanceRepositoryImpl implements AttendanceRepository {
  AttendanceRepositoryImpl(this._remote);

  final AttendanceRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<ClassInfo>>> teacherClasses() =>
      // Requires class_sections + enrollment counts (0002). Wired in Phase 2.
      Future.value(
        const Left(
          UnknownFailure('teacherClasses is wired in Phase 2 (needs 0002).'),
        ),
      );

  @override
  Future<Either<Failure, List<StudentAttendance>>> rosterForClass({
    required String classId,
    required DateTime date,
  }) =>
      // Roster = students(class) LEFT JOIN attendance(date). Wired in Phase 2.
      Future.value(
        const Left(
          UnknownFailure('rosterForClass is wired in Phase 2 (needs 0002).'),
        ),
      );

  @override
  Future<Either<Failure, Unit>> saveAttendance({
    required String classId,
    required DateTime date,
    required List<StudentAttendance> entries,
  }) =>
      guard(() async {
        final day = DateTime(date.year, date.month, date.day)
            .toIso8601String()
            .split('T')
            .first;
        final rows = [
          for (final e in entries)
            {
              'student_id': e.studentId,
              'class_id': classId,
              'date': day,
              'status': e.status,
            },
        ];
        // Idempotent per (student_id, date): re-marking updates the row.
        await _remote.client
            .from('attendance')
            .upsert(rows, onConflict: 'student_id,date');
        return unit;
      });
}
