/// Offline [StudentRepository] — seeded from the shared roster on first launch,
/// then durably persisted to a Hive box so data survives closing/reopening the
/// app (no Supabase backend). Swapped for Supabase in Phase 2.
library;

import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/id_sequence.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../../domain/entities/student.dart';
import '../../../domain/entities/student_enrollment_import.dart';
import '../../../domain/repositories/student_repository.dart';
import '../../persistence/student_json.dart';
import 'mock_student_data.dart';

class MockStudentRepository implements StudentRepository {
  MockStudentRepository()
    : _store = JsonBoxStore<Student>(
        HiveBoxes.students,
        encode: studentToJson,
        decode: studentFromJson,
        idOf: (s) => s.id,
      ) {
    final loaded = _store.readAll();
    if (_store.isEmpty) {
      _students = seedStudents().toList();
      _store.putAll(_students);
      AppMetaStore.setInt(_schemaKey, _schemaVersion);
    } else if (AppMetaStore.getInt(_schemaKey) < _schemaVersion) {
      // Migration: earlier builds wrote rows that predate the demo-student
      // logins and the client class ids. This used to be inferred by sniffing
      // the CONTENT of the box and answered with `_store.clear()` — so an admin
      // deleting a seeded demo student, or the last `g-`/`b-` class student,
      // silently wiped every real admission on the next launch.
      //
      // Now it is an explicit, once-only schema bump that REFRESHES the seed
      // rows in place and keeps everything the user entered.
      _students = _migrate(loaded);
      _store.putAll(_students);
      AppMetaStore.setInt(_schemaKey, _schemaVersion);
    } else {
      _students = loaded;
    }
    // Resume the id counter past what is already stored; restarting used to
    // re-mint `std-new-101` and overwrite the previous session's student.
    _seq = highestSequence(_students.map((s) => s.id), 'std-new-', floor: 100);
  }

  /// Bump when [seedStudents] changes shape in a way existing boxes must pick
  /// up. Seed rows are replaced; user-entered rows are always preserved.
  static const _schemaVersion = 3;
  static const _schemaKey = 'students.schemaVersion';

  static List<Student> _migrate(List<Student> loaded) {
    final seeds = seedStudents().toList();
    final seedIds = {for (final s in seeds) s.id};
    return [
      ...seeds,
      // Anything the admin created (or a seed row that has since been given a
      // new id) survives the migration untouched.
      for (final s in loaded)
        if (!seedIds.contains(s.id)) s,
    ];
  }

  final JsonBoxStore<Student> _store;
  late final List<Student> _students;
  late int _seq;

  String? _className(String? classId) {
    if (classId == null) return null;
    for (final c in roster.seedClasses) {
      if (c.id == classId) return c.name;
    }
    return null;
  }

  String? _sectionName(String? sectionId) {
    if (sectionId == null) return null;
    for (final s in seedSections) {
      if (s.id == sectionId) return s.name;
    }
    return null;
  }

  @override
  Future<List<Student>> getStudents() async => List.unmodifiable(_students);

  @override
  Future<void> addStudent(StudentInput input) async {
    final student = _fromInput(
      id: 'std-new-${++_seq}',
      input: input,
      status: StudentStatus.active,
    );
    _students.add(student);
    await _store.put(student);
  }

  @override
  Future<StudentEnrollmentImportResult> importEnrollment({
    required String campus,
    required List<StudentEnrollmentImportRow> rows,
  }) => throw UnsupportedError(
    'Connect and sign in to Supabase as an administrator before importing a campus roster.',
  );

  @override
  Future<void> updateStudent({
    required String id,
    required StudentInput input,
    required String status,
  }) async {
    final i = _students.indexWhere((s) => s.id == id);
    if (i == -1) return;
    final existing = _students[i];
    _students[i] = _fromInput(id: id, input: input, status: status).copyWith(
      // Preserve fields the core form doesn't edit.
      admissionDate: input.admissionDate ?? existing.admissionDate,
      username: existing.username,
      credentialSet: existing.credentialSet,
      expulsionReason: existing.expulsionReason,
      freezeReason: existing.freezeReason,
      freezeDate: existing.freezeDate,
      graduationYear: existing.graduationYear,
      legacyHistoryNote: existing.legacyHistoryNote,
    );
    await _store.put(_students[i]);
  }

  @override
  Future<void> setStatus({
    required String id,
    required String status,
    String? expulsionReason,
    String? freezeReason,
    int? graduationYear,
  }) async {
    final i = _students.indexWhere((s) => s.id == id);
    if (i == -1) return;
    _students[i] = _students[i].copyWith(
      status: status,
      // Set the metadata for the target status; clear it when returning active.
      expulsionReason: status == StudentStatus.expelled
          ? expulsionReason
          : (status == StudentStatus.active
                ? null
                : _students[i].expulsionReason),
      freezeReason: status == StudentStatus.frozen
          ? freezeReason
          : (status == StudentStatus.active ? null : _students[i].freezeReason),
      freezeDate: status == StudentStatus.frozen ? DateTime.now() : null,
      graduationYear: status == StudentStatus.graduated
          ? (graduationYear ?? DateTime.now().year)
          : _students[i].graduationYear,
    );
    await _store.put(_students[i]);
  }

  @override
  Future<void> setCredentials({required String id, String? username}) async {
    final i = _students.indexWhere((s) => s.id == id);
    if (i == -1) return;
    _students[i] = _students[i].copyWith(
      username: username ?? _students[i].username,
      credentialSet: true,
    );
    await _store.put(_students[i]);
  }

  @override
  Future<({int resetCount, int skippedCount, int failedCount})>
  resetStudentPasswords({String? studentId, required String temporaryPassword}) {
    throw UnsupportedError('Student passwords require a configured Supabase connection.');
  }

  @override
  Future<void> setLegacyHistory({
    required String id,
    required String note,
  }) async {
    final i = _students.indexWhere((s) => s.id == id);
    if (i == -1) return;
    _students[i] = _students[i].copyWith(legacyHistoryNote: note);
    await _store.put(_students[i]);
  }

  @override
  Future<void> deleteStudent(String id) async {
    _students.removeWhere((s) => s.id == id);
    await _store.delete(id);
  }

  Student _fromInput({
    required String id,
    required StudentInput input,
    required String status,
  }) => Student(
    id: id,
    fullName: input.fullName,
    firstName: input.firstName,
    lastName: input.lastName,
    bFormCnic: input.bFormCnic,
    nationality: input.nationality,
    email: input.email,
    gender: input.gender,
    dateOfBirth: input.dateOfBirth,
    rollNumber: input.rollNumber,
    registrationNumber: input.registrationNumber,
    classId: input.classId,
    className: _className(input.classId),
    sectionId: input.sectionId,
    sectionName: _sectionName(input.sectionId),
    admissionDate: input.admissionDate,
    entryTestDate: input.entryTestDate,
    entryTestResult: input.entryTestResult,
    marksPercent: input.marksPercent,
    hasScholarship: input.hasScholarship,
    isHostelStudent: input.isHostelStudent,
    fatherName: input.fatherName,
    fatherCnic: input.fatherCnic,
    fatherJob: input.fatherJob,
    motherName: input.motherName,
    motherJob: input.motherJob,
    guardianPhone: input.guardianPhone,
    address: input.address,
    status: status,
  );
}
