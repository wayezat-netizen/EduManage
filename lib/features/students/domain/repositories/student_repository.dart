import '../entities/student.dart';

abstract class StudentRepository {
  Future<List<Student>> getStudents();
  Future<void> addStudent({
    required String fullName,
    String? rollNumber,
    String? classId,
    String? sectionId,
    String? gender,
    DateTime? dateOfBirth,
    String? guardianName,
    String? guardianPhone,
  });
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
  });
  Future<void> deleteStudent(String id);
}
