/// Concrete [AttendanceRepository] backed by Supabase.
///
/// ── Schema note (important) ────────────────────────────────────────────────
/// The live database has no `class_sections` table: `sections` IS the roster
/// unit ("9-A", "Class 1 (Girls)") and it is what `students.section_id` and
/// `attendance.section_id` point at. `classes` is the coarser grouping above it
/// (`sections.class_id → classes.id`). See `0008_live_schema_reconcile.sql`.
///
/// The `classId` travelling through this repository's API is therefore a
/// **section id** — the same id the class picker, the roster and the attendance
/// rows all key on.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/class_info.dart';
import '../../domain/entities/student_attendance.dart';
import '../../domain/repositories/attendance_repository.dart';
import '../datasources/attendance_remote_data_source.dart';

class AttendanceRepositoryImpl implements AttendanceRepository {
  AttendanceRepositoryImpl(this._remote);

  final AttendanceRemoteDataSource _remote;

  static String _dateOnly(DateTime d) =>
      DateTime(d.year, d.month, d.day).toIso8601String().split('T').first;

  /// The `staff.id` of the signed-in teacher, or null when the session is not
  /// linked to a staff row (e.g. an offline/demo login).
  Future<String?> _currentStaffId() async {
    final userId = _remote.client.auth.currentUser?.id;
    if (userId == null) return null;
    final rows = await _remote.client
        .from(Tables.staff)
        .select('id')
        .eq('profile_id', userId)
        .isFilter('deleted_at', null)
        .limit(1);
    return rows.isEmpty ? null : rows.first['id'] as String;
  }

  /// The sections the signed-in teacher may mark.
  ///
  /// `teacher_subject_assignments.class_id` is a plain uuid with no FK, so it
  /// is resolved permissively: first as a section id directly, and any id that
  /// matches no section is treated as a `classes.id` and expanded to every
  /// section under it.
  @override
  Future<Either<Failure, List<ClassInfo>>> teacherClasses() => guard(() async {
    final staffId = await _currentStaffId();
    if (staffId == null) return const <ClassInfo>[];

    final assignments = await _remote.client
        .from(Tables.teacherAssignments)
        .select('class_id, class_name, curriculum_type')
        .eq('staff_id', staffId)
        .isFilter('deleted_at', null);
    if (assignments.isEmpty) return const <ClassInfo>[];

    final assignedIds = {
      for (final a in assignments)
        if (a['class_id'] != null) a['class_id'] as String,
    };
    if (assignedIds.isEmpty) return const <ClassInfo>[];

    // Sections named directly by an assignment.
    final direct = await _remote.client
        .from(Tables.sections)
        .select('id, name, curriculum_type')
        .inFilter('id', assignedIds.toList())
        .isFilter('deleted_at', null);
    final resolved = <String, Map<String, dynamic>>{
      for (final row in direct) row['id'] as String: row,
    };

    // Anything left over is a `classes.id` — expand it to its sections.
    final unresolved = assignedIds.difference(resolved.keys.toSet());
    if (unresolved.isNotEmpty) {
      final viaClass = await _remote.client
          .from(Tables.sections)
          .select('id, name, curriculum_type')
          .inFilter('class_id', unresolved.toList())
          .isFilter('deleted_at', null);
      for (final row in viaClass) {
        resolved[row['id'] as String] = row;
      }
    }
    if (resolved.isEmpty) return const <ClassInfo>[];

    // One round trip for every roster size, grouped client-side.
    final students = await _remote.client
        .from(Tables.students)
        .select('section_id')
        .inFilter('section_id', resolved.keys.toList())
        .eq('status', 'active')
        .isFilter('deleted_at', null);
    final counts = <String, int>{};
    for (final row in students) {
      final sectionId = row['section_id'] as String?;
      if (sectionId != null) counts[sectionId] = (counts[sectionId] ?? 0) + 1;
    }

    // An assignment's own curriculum_type wins over the section's, since it is
    // what the admin picked when assigning the teacher.
    final curriculumByClassId = <String, String>{
      for (final a in assignments)
        if (a['class_id'] != null && a['curriculum_type'] != null)
          a['class_id'] as String: a['curriculum_type'] as String,
    };

    return [
      for (final entry in resolved.entries)
        ClassInfo(
          id: entry.key,
          name: entry.value['name'] as String? ?? '—',
          studentCount: counts[entry.key] ?? 0,
          curriculumType:
              curriculumByClassId[entry.key] ??
              entry.value['curriculum_type'] as String? ??
              CurriculumType.junior,
        ),
    ]..sort((a, b) => a.name.compareTo(b.name));
  });

  @override
  Future<Either<Failure, List<StudentAttendance>>> rosterForClass({
    required String classId,
    required DateTime date,
  }) => guard(() async {
    final day = _dateOnly(date);
    final students = await _remote.client
        .from(Tables.students)
        .select('id, full_name, roll_no')
        .eq('section_id', classId)
        .eq('status', 'active')
        .isFilter('deleted_at', null)
        .order('roll_no');
    final attendance = await _remote.client
        .from(Tables.attendance)
        .select('student_id, status, remarks')
        .eq('section_id', classId)
        .eq('attendance_date', day);
    final marked = <String, Map<String, dynamic>>{
      for (final row in attendance) row['student_id'] as String: row,
    };
    return [
      for (final student in students)
        StudentAttendance(
          studentId: student['id'] as String,
          studentName: student['full_name'] as String? ?? '—',
          rollNo: student['roll_no']?.toString() ?? '—',
          status:
              marked[student['id']]?['status'] as String? ??
              AttendanceStatus.present,
          remarks: marked[student['id']]?['remarks'] as String?,
        ),
    ];
  });

  /// Idempotent per (student, section, date): an existing row for the day is
  /// updated in place rather than duplicated. Matching is done on the primary
  /// key so this does not depend on a unique index existing on the table.
  @override
  Future<Either<Failure, Unit>> saveAttendance({
    required String classId,
    required DateTime date,
    required List<StudentAttendance> entries,
  }) => guard(() async {
    if (entries.isEmpty) return unit;
    final day = _dateOnly(date);

    final sectionRows = await _remote.client
        .from(Tables.sections)
        .select('school_id')
        .eq('id', classId)
        .limit(1);
    if (sectionRows.isEmpty) {
      throw StateError('The selected class no longer exists.');
    }
    final schoolId = sectionRows.first['school_id'] as String;

    final existing = await _remote.client
        .from(Tables.attendance)
        .select('id, student_id')
        .eq('section_id', classId)
        .eq('attendance_date', day);
    final existingIdByStudent = <String, String>{
      for (final row in existing) row['student_id'] as String: row['id'] as String,
    };

    final markedBy = _remote.client.auth.currentUser?.id;
    final rows = [
      for (final e in entries)
        {
          'id': ?existingIdByStudent[e.studentId],
          'school_id': schoolId,
          'student_id': e.studentId,
          'section_id': classId,
          'attendance_date': day,
          'status': e.status,
          'remarks': e.remarks,
          'marked_by': ?markedBy,
        },
    ];
    await _remote.client.from(Tables.attendance).upsert(rows);
    return unit;
  });
}
