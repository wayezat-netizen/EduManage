/// Phase-1 in-memory [AttendanceRepository] — canned rosters, no backend. Lets
/// the Mark Attendance flow be built and demoed before Supabase tables/RLS are
/// wired (build_plan §8, Phase 1). Swapped for [AttendanceRepositoryImpl] in
/// Phase 2.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/error/failure.dart';
import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../domain/entities/class_info.dart';
import '../../../domain/entities/student_attendance.dart';
import '../../../domain/repositories/attendance_repository.dart';
import '../../persistence/attendance_json.dart';
import 'mock_attendance_data.dart';

class InMemoryAttendanceRepository implements AttendanceRepository {
  InMemoryAttendanceRepository() : _rosters = seedRosters() {
    // Marked attendance is now durable. It used to live only in `_saved`, so a
    // teacher who marked a full class, saw "Attendance saved." and restarted
    // the app found the day blank again — while the Fees module beside it
    // remembered everything.
    _saved.addAll(_store.readAll());
  }

  /// Default roster per class id.
  final Map<String, List<StudentAttendance>> _rosters;

  final _store = JsonListStore<StudentAttendance>(
    HiveBoxes.attendance,
    encode: studentAttendanceToJson,
    decode: studentAttendanceFromJson,
  );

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

  /// In memory this is just the day-by-day read, which costs nothing here. It
  /// answers for EVERY day in the range — saved marks where they exist, the
  /// default roster otherwise — exactly as [rosterForClass] does.
  @override
  Future<Either<Failure, Map<DateTime, List<StudentAttendance>>>>
  rosterForRange({
    required String classId,
    required DateTime from,
    required DateTime to,
  }) async {
    final base = _rosters[classId];
    if (base == null) {
      return const Left(ValidationFailure('Unknown class.'));
    }
    final out = <DateTime, List<StudentAttendance>>{};
    for (
      var day = DateTime(from.year, from.month, from.day);
      !day.isAfter(to);
      day = day.add(const Duration(days: 1))
    ) {
      out[day] = List.of(_saved[_key(classId, day)] ?? base);
    }
    return Right(out);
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
      (e) => !AttendanceStatus.values.contains(e.status),
    );
    if (invalid) {
      return const Left(ValidationFailure('Invalid attendance status.'));
    }
    final key = _key(classId, date);
    _saved[key] = List.of(entries);
    persistInBackground(_store.put(key, _saved[key]!), 'attendance $key');
    return const Right(unit);
  }
}
