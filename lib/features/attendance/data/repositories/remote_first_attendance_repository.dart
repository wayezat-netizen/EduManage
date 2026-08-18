/// Picks the live [AttendanceRepositoryImpl] when the signed-in teacher
/// actually resolves to assigned classes in the school database, and the
/// offline [InMemoryAttendanceRepository] otherwise.
///
/// Same rationale as `RemoteFirstStudentRepository`: the Supabase project is
/// reachable but RLS-gated, so a demo/offline session sees no assignments. The
/// source is resolved once per instance so the roster a teacher edits and the
/// backend it saves to are always the same one.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/class_info.dart';
import '../../domain/entities/student_attendance.dart';
import '../../domain/repositories/attendance_repository.dart';

class RemoteFirstAttendanceRepository implements AttendanceRepository {
  RemoteFirstAttendanceRepository(this._remote, this._offline);

  final AttendanceRepository _remote;
  final AttendanceRepository _offline;

  Future<(AttendanceRepository, Either<Failure, List<ClassInfo>>)>? _resolved;

  Future<(AttendanceRepository, Either<Failure, List<ClassInfo>>)>
  _resolve() async {
    final result = await _remote.teacherClasses();
    final useRemote = result.getOrElse((_) => const []).isNotEmpty;
    if (useRemote) return (_remote, result);
    return (_offline, await _offline.teacherClasses());
  }

  Future<AttendanceRepository> _source() async =>
      (await (_resolved ??= _resolve())).$1;

  /// Reuses the probe's result — resolving the source already fetched it.
  @override
  Future<Either<Failure, List<ClassInfo>>> teacherClasses() async =>
      (await (_resolved ??= _resolve())).$2;

  @override
  Future<Either<Failure, List<StudentAttendance>>> rosterForClass({
    required String classId,
    required DateTime date,
  }) async =>
      (await _source()).rosterForClass(classId: classId, date: date);

  @override
  Future<Either<Failure, Map<DateTime, List<StudentAttendance>>>>
  rosterForRange({
    required String classId,
    required DateTime from,
    required DateTime to,
  }) async =>
      (await _source()).rosterForRange(classId: classId, from: from, to: to);

  @override
  Future<Either<Failure, Unit>> saveAttendance({
    required String classId,
    required DateTime date,
    required List<StudentAttendance> entries,
  }) async => (await _source()).saveAttendance(
    classId: classId,
    date: date,
    entries: entries,
  );
}
