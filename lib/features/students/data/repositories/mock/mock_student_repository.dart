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
  Future<void> addStudent({
    required String fullName,
    String? rollNumber,
    String? classId,
    String? sectionId,
    String? gender,
    DateTime? dateOfBirth,
    String? guardianName,
    String? guardianPhone,
  }) async {
    _students.add(
      Student(
        id: 'std-new-${++_seq}',
        fullName: fullName,
        rollNumber: rollNumber,
        classId: classId,
        className: _className(classId),
        sectionId: sectionId,
        sectionName: _sectionName(sectionId),
        gender: gender,
        dateOfBirth: dateOfBirth,
        status: StudentStatus.active,
        guardianName: guardianName,
        guardianPhone: guardianPhone,
      ),
    );
  }

  @override
  Future<void> updateStudent({
    required String id,
    required String fullName,
    String? rollNumber,
    String? classId,
    String? sectionId,
    String? gender,
    DateTime? dateOfBirth,
    String? guardianName,
    String? guardianPhone,
    required String status,
  }) async {
    final i = _students.indexWhere((s) => s.id == id);
    if (i == -1) return;
    _students[i] = _students[i].copyWith(
      fullName: fullName,
      rollNumber: rollNumber,
      classId: classId,
      className: _className(classId),
      sectionId: sectionId,
      sectionName: _sectionName(sectionId),
      gender: gender,
      dateOfBirth: dateOfBirth,
      guardianName: guardianName,
      guardianPhone: guardianPhone,
      status: status,
    );
  }

  @override
  Future<void> deleteStudent(String id) async {
    _students.removeWhere((s) => s.id == id);
  }
}
