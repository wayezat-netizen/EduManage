/// Supabase-backed [StudentRepository] — reads the real `students` table.
///
/// ── Schema note (important) ────────────────────────────────────────────────
/// The live database does NOT have the `class_sections` table the 0002
/// migration describes. The deployed shape (see `0008_live_schema_reconcile
/// .sql`) is:
///
///   classes  (id, school_id, name, curriculum_type)         ← "Class 9"
///   sections (id, school_id, name, class_name, class_id,    ← "9-A"
///             curriculum_type, class_teacher_id, capacity)
///   students (id, school_id, section_id, class_id, roll_no, full_name,
///             guardian_name, guardian_phone, gender, status, admission_date,
///             date_of_birth, address, deleted_at)
///
/// Probed 2026-08-18: `entry_test_result` and `curriculum_type` are NOT on the
/// live students table (they were listed here once and are not) — writing
/// either fails the whole insert with 42703.
///
/// `sections` is the roster unit — the thing a student sits in, attendance is
/// recorded against, and a teacher is assigned to. So it maps onto the app's
/// [Student.classId] / [Student.className] (which every roster, filter and
/// class picker in the app keys on), while the coarser `classes` grouping maps
/// onto [Student.sectionId] / [Student.sectionName].
///
/// Writes are narrow by necessity, not by policy: only columns the live table
/// actually has are written. Admission (insert), lifecycle and placement
/// updates all work; what the app captures beyond these columns lives in the
/// offline plan/scholarship records instead.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../domain/entities/student.dart';
import '../../../domain/entities/student_enrollment_import.dart';
import '../../../domain/repositories/student_repository.dart';
import '../mock/mock_student_data.dart' show StudentStatus;

class SupabaseStudentRepository implements StudentRepository {
  SupabaseStudentRepository(this._client);
  final SupabaseClient _client;

  /// Every column the entity can actually be populated from, plus the two
  /// embedded labels. Columns absent from the live table (b-form, parent CNIC,
  /// scholarship flags, credentials…) simply stay null on the entity.
  static const _columns =
      'id, section_id, class_id, roll_no, full_name, gender, status, '
      'guardian_name, guardian_phone, date_of_birth, admission_date, address, '
      'sections(id, name, class_name), classes(id, name)';

  static DateTime? _date(dynamic value) =>
      value == null ? null : DateTime.tryParse(value as String);

  static String _dateOnly(DateTime d) =>
      DateTime(d.year, d.month, d.day).toIso8601String().split('T').first;

  Student _toEntity(Map<String, dynamic> row) {
    final section = row['sections'] as Map<String, dynamic>?;
    final schoolClass = row['classes'] as Map<String, dynamic>?;
    return Student(
      id: row['id'] as String,
      fullName: row['full_name'] as String? ?? '',
      gender: row['gender'] as String?,
      dateOfBirth: _date(row['date_of_birth']),
      rollNumber: row['roll_no']?.toString(),
      // The roster unit (a `sections` row) is the app's "class". Older live
      // admissions stored that same id in `class_id`, so retain it as a
      // fallback instead of rendering an otherwise valid student as unplaced.
      classId: row['section_id'] as String? ?? row['class_id'] as String?,
      className:
          section?['name'] as String? ?? schoolClass?['name'] as String?,
      // The coarser `classes` grouping is the app's "section".
      sectionId: row['class_id'] as String?,
      sectionName:
          schoolClass?['name'] as String? ?? section?['class_name'] as String?,
      admissionDate: _date(row['admission_date']),
      // The live table has no separate father/mother columns — a single
      // `guardian_name` stands in for the parent shown on the roster.
      fatherName: row['guardian_name'] as String?,
      guardianPhone: row['guardian_phone'] as String?,
      address: row['address'] == null
          ? null
          : StudentAddress(line: row['address'] as String),
      status: row['status'] as String? ?? StudentStatus.active,
    );
  }

  @override
  Future<List<Student>> getStudents() async {
    final rows = await _client
        .from('students')
        .select(_columns)
        .isFilter('deleted_at', null)
        .order('full_name');
    return rows.map(_toEntity).toList();
  }

  /// The subset of [StudentInput] that exists as real columns.
  ///
  /// `roll_no` is an INTEGER column on the live table (the entity carries it as
  /// a string), so a non-numeric roll number is left untouched rather than
  /// failing the whole write.
  Map<String, dynamic> _payload(StudentInput input) => {
    'full_name': input.fullName,
    'roll_no': ?int.tryParse(input.rollNumber ?? ''),
    // See the class/section mapping note in the library doc.
    'section_id': input.classId,
    'class_id': input.sectionId,
    'gender': input.gender,
    'guardian_name': input.fatherName,
    'guardian_phone': input.guardianPhone,
    'address': ?input.address?.line,
    if (input.dateOfBirth != null)
      'date_of_birth': _dateOnly(input.dateOfBirth!),
    if (input.admissionDate != null)
      'admission_date': _dateOnly(input.admissionDate!),
  };

  /// The tenant the new row belongs to. `students.school_id` is NOT NULL, and
  /// the app has no session-level tenant, so it is taken from the section the
  /// student is being admitted into and falls back to the school itself.
  Future<String> _schoolIdFor(StudentInput input) async {
    final sectionId = input.classId;
    if (sectionId != null) {
      final row = await _client
          .from('sections')
          .select('school_id')
          .eq('id', sectionId)
          .maybeSingle();
      final id = row?['school_id'] as String?;
      if (id != null) return id;
    }
    final school = await _client
        .from('schools')
        .select('id')
        .limit(1)
        .maybeSingle();
    final id = school?['id'] as String?;
    if (id == null) {
      throw StateError('No school row to admit this student into.');
    }
    return id;
  }

  /// Admits a student — the approval step of the admission flow. Only the
  /// columns the live table actually has are written; everything the form
  /// captures beyond them (b-form, parent CNICs, scholarship flags) has no
  /// home here and is held by the offline plan/scholarship records instead.
  @override
  Future<void> addStudent(StudentInput input) async {
    await _client.from('students').insert({
      ..._payload(input),
      'school_id': await _schoolIdFor(input),
      'status': StudentStatus.active,
    });
  }

  @override
  Future<StudentEnrollmentImportResult> importEnrollment({
    required String campus,
    required List<StudentEnrollmentImportRow> rows,
  }) async {
    final data = await _client.rpc(
      'import_enrolment_roster',
      params: {'p_campus': campus, 'p_rows': [for (final row in rows) row.toJson()]},
    );
    if (data is! Map) throw StateError('Unexpected response from student import.');
    return StudentEnrollmentImportResult.fromJson(Map<String, dynamic>.from(data));
  }

  @override
  Future<void> updateStudent({
    required String id,
    required StudentInput input,
    required String status,
  }) async {
    await _client
        .from('students')
        .update({..._payload(input), 'status': status})
        .eq('id', id);
  }

  /// Only `status` exists on the live table — the reason/graduation-year
  /// metadata has no column, so it is not silently dropped into nowhere.
  @override
  Future<void> setStatus({
    required String id,
    required String status,
    String? expulsionReason,
    String? freezeReason,
    int? graduationYear,
  }) async {
    await _client.from('students').update({'status': status}).eq('id', id);
  }

  @override
  Future<void> setCredentials({required String id, String? username}) async {
    throw UnsupportedError(
      'Student login credentials are not stored on the school database.',
    );
  }

  @override
  Future<({int resetCount, int skippedCount, int failedCount})>
  resetStudentPasswords({String? studentId, required String temporaryPassword}) async {
    final response = await _client.functions.invoke(
      'reset-student-passwords',
      body: {
        'temporaryPassword': temporaryPassword,
        if (studentId != null) 'studentIds': [studentId],
      },
    );
    final data = response.data;
    if (data is! Map) throw StateError('Unexpected password-reset response.');
    int count(String key) => (data[key] as num?)?.toInt() ?? 0;
    return (
      resetCount: count('resetCount'),
      skippedCount: count('skippedCount'),
      failedCount: count('failedCount'),
    );
  }

  @override
  Future<void> setLegacyHistory({
    required String id,
    required String note,
  }) async {
    throw UnsupportedError(
      'Legacy exam history is not stored on the school database.',
    );
  }

  /// Soft delete — the table carries `deleted_at` and every read filters on it.
  @override
  Future<void> deleteStudent(String id) async {
    await _client
        .from('students')
        .update({'deleted_at': DateTime.now().toIso8601String()})
        .eq('id', id);
  }
}
