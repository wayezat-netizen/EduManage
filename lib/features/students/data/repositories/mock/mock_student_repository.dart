/// Phase-1 in-memory [StudentRepository] — seeded from the shared roster, no
/// backend. Replaces the Supabase impl for offline/demo (which threw when no
/// Supabase client was initialised). Swapped for Supabase in Phase 2.
library;

import '../../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../../domain/entities/student.dart';
import '../../../domain/repositories/student_repository.dart';
import 'mock_student_data.dart';

class MockStudentRepository implements StudentRepository {
  MockStudentRepository() : _students = seedStudents().toList();

  final List<Student> _students;
  var _seq = 100;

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
    _students.add(
      _fromInput(
        id: 'std-new-${++_seq}',
        input: input,
        status: StudentStatus.active,
      ),
    );
  }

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
          : (status == StudentStatus.active ? null : _students[i].expulsionReason),
      freezeReason: status == StudentStatus.frozen
          ? freezeReason
          : (status == StudentStatus.active ? null : _students[i].freezeReason),
      freezeDate: status == StudentStatus.frozen ? DateTime.now() : null,
      graduationYear: status == StudentStatus.graduated
          ? (graduationYear ?? DateTime.now().year)
          : _students[i].graduationYear,
    );
  }

  @override
  Future<void> setCredentials({required String id, String? username}) async {
    final i = _students.indexWhere((s) => s.id == id);
    if (i == -1) return;
    _students[i] = _students[i].copyWith(
      username: username ?? _students[i].username,
      credentialSet: true,
    );
  }

  @override
  Future<void> setLegacyHistory({
    required String id,
    required String note,
  }) async {
    final i = _students.indexWhere((s) => s.id == id);
    if (i == -1) return;
    _students[i] = _students[i].copyWith(legacyHistoryNote: note);
  }

  @override
  Future<void> deleteStudent(String id) async {
    _students.removeWhere((s) => s.id == id);
  }

  Student _fromInput({
    required String id,
    required StudentInput input,
    required String status,
  }) =>
      Student(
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
