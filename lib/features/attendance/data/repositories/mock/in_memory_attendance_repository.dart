/// Phase-1 in-memory [AttendanceRepository] — canned rosters, no backend. Lets
/// the Mark Attendance flow be built and demoed before Supabase tables/RLS are
/// wired (build_plan §8, Phase 1). Swapped for [AttendanceRepositoryImpl] in
/// Phase 2.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/error/failure.dart';
import '../../../domain/entities/class_info.dart';
import '../../../domain/entities/student_attendance.dart';
import '../../../domain/repositories/attendance_repository.dart';
import 'mock_attendance_data.dart';

class InMemoryAttendanceRepository implements AttendanceRepository {
  InMemoryAttendanceRepository() : _rosters = seedRosters();

  /// Default roster per class id.
  final Map<String, List<StudentAttendance>> _rosters;

  /// Saved marks keyed by `"$classId|$yyyy-mm-dd"`.
  final Map<String, List<StudentAttendance>> _saved = {};

  static String _key(String classId, DateTime date) =>
      '$classId|${date.year}-${date.month}-${date.day}';

  @override
  Future<Either<Failure, List<ClassInfo>>> teacherClasses() async =>
      const Right(seedClasses);

  @override
  Future<Either<Failure, List<StudentAttendance>>> rosterForClass({
    required String classId,
    required DateTime date,
  }) async {
    // Return a previously-saved roster for this date if one exists; otherwise
    // the default roster (all present).
    final saved = _saved[_key(classId, date)];
    if (saved != null) return Right(List.of(saved));

    final base = _rosters[classId];
    if (base == null) {
      return const Left(ValidationFailure('Unknown class.'));
    }
    return Right(List.of(base));
  }

  @override
  Future<Either<Failure, Unit>> saveAttendance({
    required String classId,
    required DateTime date,
    required List<StudentAttendance> entries,
  }) async {
    if (!_rosters.containsKey(classId)) {
      return const Left(ValidationFailure('Unknown class.'));
    }
    final invalid = entries.any(
      (e) => e.status != AttendanceStatus.present &&
          e.status != AttendanceStatus.absent &&
          e.status != AttendanceStatus.leave,
    );
    if (invalid) {
      return const Left(ValidationFailure('Invalid attendance status.'));
    }
    _saved[_key(classId, date)] = List.of(entries);
    return const Right(unit);
  }
}
