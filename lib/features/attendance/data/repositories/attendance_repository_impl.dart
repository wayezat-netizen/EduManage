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

  /// The signed-in user's `profiles` row (role + school), or null when the
  /// session has no profile. Read before the staff lookup because an admin has
  /// no `staff` row at all — see [teacherClasses].
  Future<({String role, String? schoolId})?> _currentProfile() async {
    final userId = _remote.client.auth.currentUser?.id;
    if (userId == null) return null;
    final rows = await _remote.client
        .from(Tables.profiles)
        .select('role, school_id')
        .eq('id', userId)
        .limit(1);
    if (rows.isEmpty) return null;
    return (
      role: rows.first['role'] as String? ?? '',
      schoolId: rows.first['school_id'] as String?,
    );
  }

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

  /// Every section in [schoolId] — what an **admin** may mark and report on.
  ///
  /// An admin has no `teacher_subject_assignments` rows (and usually no `staff`
  /// row either), so resolving their picker the teacher way returned an empty
  /// list: the Class dropdown on Mark Attendance and Attendance Reports was
  /// permanently blank, which in turn left Save and Create Report permanently
  /// disabled. Their scope is the whole school, not one timetable.
  Future<List<ClassInfo>> _schoolSections(String? schoolId) async {
    final query = _remote.client
        .from(Tables.sections)
        .select('id, name, class_id, curriculum_type')
        .isFilter('deleted_at', null);
    final rows = schoolId == null
        ? await query
        : await query.eq('school_id', schoolId);
    return _toClassInfo({
      for (final row in rows) row['id'] as String: row,
    });
  }

  /// Roster sizes + the [ClassInfo] mapping, shared by the admin (whole school)
  /// and teacher (assigned sections) paths so the two can never disagree about
  /// a class's name, curriculum or student count.
  ///
  /// [curriculumByKey] is the teacher path's `class_id|class_name` override,
  /// since the same group id can carry different curricula per section.
  Future<List<ClassInfo>> _toClassInfo(
    Map<String, Map<String, dynamic>> sections, {
    Map<String, String> curriculumByKey = const {},
  }) async {
    if (sections.isEmpty) return const <ClassInfo>[];

    // One round trip for every roster size, grouped client-side.
    final students = await _remote.client
        .from(Tables.students)
        .select('section_id')
        .inFilter('section_id', sections.keys.toList())
        .eq('status', 'active')
        .isFilter('deleted_at', null);
    final counts = <String, int>{};
    for (final row in students) {
      final sectionId = row['section_id'] as String?;
      if (sectionId != null) counts[sectionId] = (counts[sectionId] ?? 0) + 1;
    }

    return [
      for (final entry in sections.entries)
        ClassInfo(
          id: entry.key,
          name: entry.value['name'] as String? ?? '—',
          studentCount: counts[entry.key] ?? 0,
          curriculumType:
              curriculumByKey['${entry.value['class_id']}|${entry.value['name']}'] ??
              entry.value['curriculum_type'] as String? ??
              CurriculumType.junior,
        ),
    ]..sort((a, b) => a.name.compareTo(b.name));
  }

  /// The sections the signed-in user may mark: every section of their school
  /// for an admin, and only their own assignments for a teacher.
  ///
  /// `teacher_subject_assignments.class_id` is a plain uuid with no FK. In the
  /// live data it is usually a `classes.id` **group** id (e.g. "Class 8"),
  /// which can contain multiple sections ("8-A", "8-B", ...). The group id
  /// alone is NOT enough to know which section the teacher was assigned —
  /// `class_name` on the assignment row carries the actual section name
  /// ("8-A"). Both must be matched together, otherwise a teacher assigned to
  /// one section (e.g. "9-A") would also gain access to every sibling section
  /// under the same group ("9-B", "9-C", ...), merging rosters and attendance
  /// across teachers who should be fully isolated.
  @override
  Future<Either<Failure, List<ClassInfo>>> teacherClasses() => guard(() async {
    final profile = await _currentProfile();
    if (profile?.role == AppRole.admin.value) {
      return _schoolSections(profile!.schoolId);
    }

    final staffId = await _currentStaffId();
    if (staffId == null) return const <ClassInfo>[];

    final assignments = await _remote.client
        .from(Tables.teacherAssignments)
        .select('class_id, class_name, curriculum_type')
        .eq('staff_id', staffId)
        .isFilter('deleted_at', null);
    if (assignments.isEmpty) return const <ClassInfo>[];

    final classIds = <String>{};
    final wantedNamesByClassId = <String, Set<String>>{};
    for (final a in assignments) {
      final classId = a['class_id'] as String?;
      final className = a['class_name'] as String?;
      if (classId == null) continue;
      classIds.add(classId);
      if (className != null) {
        wantedNamesByClassId.putIfAbsent(classId, () => {}).add(className);
      }
    }
    if (classIds.isEmpty) return const <ClassInfo>[];

    // Case A: class_id is directly a section id.
    final direct = await _remote.client
        .from(Tables.sections)
        .select('id, name, class_id, curriculum_type')
        .inFilter('id', classIds.toList())
        .isFilter('deleted_at', null);
    final resolved = <String, Map<String, dynamic>>{
      for (final row in direct) row['id'] as String: row,
    };

    // Case B: class_id is a classes-group id — expand to sections, but keep
    // ONLY the section whose name matches what was actually assigned. This is
    // the access-control fix: without the name filter, a teacher assigned to
    // "9-A" would also see "9-B".
    final unresolvedGroupIds = classIds.difference(resolved.keys.toSet());
    if (unresolvedGroupIds.isNotEmpty) {
      final viaClass = await _remote.client
          .from(Tables.sections)
          .select('id, name, class_id, curriculum_type')
          .inFilter('class_id', unresolvedGroupIds.toList())
          .isFilter('deleted_at', null);
      for (final row in viaClass) {
        final groupId = row['class_id'] as String?;
        final sectionName = row['name'] as String?;
        final allowedNames = wantedNamesByClassId[groupId];
        // No recorded class_name for this assignment → fail safe by
        // excluding it, rather than granting access to every section.
        if (allowedNames != null && allowedNames.contains(sectionName)) {
          resolved[row['id'] as String] = row;
        }
      }
    }
    if (resolved.isEmpty) return const <ClassInfo>[];

    // Match curriculum_type by (class_id group, class_name) pair, since the
    // same class_id group can carry different curricula per section.
    return _toClassInfo(
      resolved,
      curriculumByKey: <String, String>{
        for (final a in assignments)
          if (a['class_id'] != null &&
              a['class_name'] != null &&
              a['curriculum_type'] != null)
            '${a['class_id']}|${a['class_name']}':
                a['curriculum_type'] as String,
      },
    );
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
        // Support both live placement conventions; see the equivalent Marks
        // Entry query. Existing student rows must stay visible for testing and
        // for taking attendance even when their legacy placement is in
        // `class_id`.
        .or('section_id.eq.$classId,class_id.eq.$classId')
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

  /// One students query plus one attendance query for the WHOLE range, then
  /// grouped by day in memory — instead of two queries per day, which is what
  /// made a term report hundreds of sequential round trips.
  @override
  Future<Either<Failure, Map<DateTime, List<StudentAttendance>>>>
  rosterForRange({
    required String classId,
    required DateTime from,
    required DateTime to,
  }) => guard(() async {
    final students = await _remote.client
        .from(Tables.students)
        .select('id, full_name, roll_no')
        .or('section_id.eq.$classId,class_id.eq.$classId')
        .isFilter('deleted_at', null)
        .order('roll_no');
    final attendance = await _remote.client
        .from(Tables.attendance)
        .select('student_id, status, remarks, attendance_date')
        .eq('section_id', classId)
        .gte('attendance_date', _dateOnly(from))
        .lte('attendance_date', _dateOnly(to));

    // day → studentId → row
    final byDay = <DateTime, Map<String, Map<String, dynamic>>>{};
    for (final row in attendance) {
      final raw = row['attendance_date'];
      final parsed = raw is String ? DateTime.tryParse(raw) : null;
      if (parsed == null) continue;
      final day = DateTime(parsed.year, parsed.month, parsed.day);
      (byDay[day] ??= {})[row['student_id'] as String] = row;
    }

    // Every day in the range gets a roster — the same answer the single-day
    // read gives, where an unmarked day still returns the class defaulted to
    // present. Returning only marked days here would have quietly changed
    // what every report counts as a school day.
    final days = <DateTime>[
      for (
        var d = DateTime(from.year, from.month, from.day);
        !d.isAfter(DateTime(to.year, to.month, to.day));
        d = d.add(const Duration(days: 1))
      )
        d,
    ];
    return {
      for (final day in days)
        day: [
          for (final student in students)
            StudentAttendance(
              studentId: student['id'] as String,
              studentName: student['full_name'] as String? ?? '—',
              rollNo: student['roll_no']?.toString() ?? '—',
              status:
                  (byDay[day] ?? const {})[student['id']]?['status'] as String? ??
                  AttendanceStatus.present,
              remarks:
                  (byDay[day] ?? const {})[student['id']]?['remarks']
                      as String?,
            ),
        ],
    };
  });

  /// Idempotent per (student, section, date): an existing row for the day is
  /// updated in place rather than duplicated. Matching is done on the primary
  /// key so this does not depend on a unique index existing on the table.
  ///
  /// NOTE: this method trusts `classId` as given by the caller. The real
  /// access-control boundary is `teacherClasses()` — the dropdown must only
  /// ever offer sections the teacher is actually assigned to, since this
  /// method itself does not re-check that here.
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

    final markedBy = await _currentStaffId();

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
