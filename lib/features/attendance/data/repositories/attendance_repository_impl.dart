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
  Future<Either<Failure, List<ClassInfo>>> teacherClasses() => guard(() async {
    final userId = _remote.client.auth.currentUser?.id;
    if (userId == null) return const <ClassInfo>[];
    final staffRows = await _remote.client
        .from('staff')
        .select('id')
        .eq('profile_id', userId)
        .isFilter('deleted_at', null);
    if (staffRows.isEmpty) return const <ClassInfo>[];

    final assignments = await _remote.client
        .from('teacher_subject_assignments')
        .select('class_id, curriculum_type, class_sections(id, name)')
        .eq('staff_id', staffRows.first['id'] as String)
        .isFilter('deleted_at', null);
    final classes = <String, ClassInfo>{};
    for (final assignment in assignments) {
      final schoolClass = assignment['class_sections'] as Map<String, dynamic>?;
      if (schoolClass == null) continue;
      final classId = schoolClass['id'] as String;
      if (classes.containsKey(classId)) continue;
      final students = await _remote.client
          .from('students')
          .select('id')
          .eq('class_id', classId)
          .eq('admission_status', 'approved')
          .isFilter('deleted_at', null);
      classes[classId] = ClassInfo(
        id: classId,
        name: schoolClass['name'] as String,
        studentCount: students.length,
        curriculumType: assignment['curriculum_type'] as String? ?? 'junior',
      );
    }
    return classes.values.toList();
  });

  @override
  Future<Either<Failure, List<StudentAttendance>>> rosterForClass({
    required String classId,
    required DateTime date,
  }) => guard(() async {
    final day = DateTime(date.year, date.month, date.day)
        .toIso8601String()
        .split('T')
        .first;
    final students = await _remote.client
        .from('students')
        .select('id, full_name, roll_no')
        .eq('class_id', classId)
        .eq('admission_status', 'approved')
        .isFilter('deleted_at', null)
        .order('roll_no');
    final attendance = await _remote.client
        .from('attendance')
        .select('student_id, status')
        .eq('class_id', classId)
        .eq('date', day)
        .isFilter('deleted_at', null);
    final statusByStudent = <String, String>{
      for (final row in attendance)
        row['student_id'] as String: row['status'] as String,
    };
    return students.map((student) => StudentAttendance(
      studentId: student['id'] as String,
      studentName: student['full_name'] as String,
      rollNo: student['roll_no'] as String? ?? '—',
      status: statusByStudent[student['id'] as String] ?? 'present',
    )).toList();
  });

  @override
  Future<Either<Failure, Unit>> saveAttendance({
    required String classId,
    required DateTime date,
    required List<StudentAttendance> entries,
  }) => guard(() async {
    final day = DateTime(
      date.year,
      date.month,
      date.day,
    ).toIso8601String().split('T').first;
    final schoolRows = await _remote.client
        .from('students')
        .select('school_id')
        .eq('class_id', classId)
        .limit(1);
    if (schoolRows.isEmpty) {
      throw StateError('The selected class has no enrolled students.');
    }
    final schoolId = schoolRows.first['school_id'] as String;
    final rows = [
      for (final e in entries)
        {
          'school_id': schoolId,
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
