import '../entities/student.dart';
import '../entities/student_enrollment_import.dart';

/// Fields an admission/edit form can supply. Grouped in a value object so the
/// repository signature stays readable as the audit's field set grows (§B.2).
class StudentInput {
  const StudentInput({
    required this.fullName,
    this.firstName,
    this.lastName,
    this.bFormCnic,
    this.nationality,
    this.email,
    this.gender,
    this.dateOfBirth,
    this.rollNumber,
    this.registrationNumber,
    this.classId,
    this.sectionId,
    this.admissionDate,
    this.entryTestDate,
    this.entryTestResult,
    this.marksPercent,
    this.hasScholarship = false,
    this.isHostelStudent = false,
    this.fatherName,
    this.fatherCnic,
    this.fatherJob,
    this.motherName,
    this.motherJob,
    this.guardianPhone,
    this.address,
  });

  final String fullName;
  final String? firstName;
  final String? lastName;
  final String? bFormCnic;
  final String? nationality;
  final String? email;
  final String? gender;
  final DateTime? dateOfBirth;
  final String? rollNumber;
  final String? registrationNumber;
  final String? classId;
  final String? sectionId;
  final DateTime? admissionDate;
  final DateTime? entryTestDate;
  final String? entryTestResult;
  final double? marksPercent;
  final bool hasScholarship;
  final bool isHostelStudent;
  final String? fatherName;
  final String? fatherCnic;
  final String? fatherJob;
  final String? motherName;
  final String? motherJob;
  final String? guardianPhone;
  final StudentAddress? address;
}

abstract class StudentRepository {
  Future<List<Student>> getStudents();

  Future<void> addStudent(StudentInput input);

  /// Imports a validated enrolment roster through the admin-only server flow.
  Future<StudentEnrollmentImportResult> importEnrollment({
    required String campus,
    required List<StudentEnrollmentImportRow> rows,
  });

  /// Update the core (form-editable) fields of an existing student.
  Future<void> updateStudent({
    required String id,
    required StudentInput input,
    required String status,
  });

  /// Change lifecycle status only (expel/graduate/freeze/unfreeze/reopen),
  /// carrying the status-specific metadata the audit's status views need.
  Future<void> setStatus({
    required String id,
    required String status,
    String? expulsionReason,
    String? freezeReason,
    int? graduationYear,
  });

  /// Mock-only: mark a student's login credentials as (re)set. No password is
  /// ever stored or returned (audit Part E #2).
  Future<void> setCredentials({required String id, String? username});

  /// Resets existing Supabase Auth accounts. An empty [studentIds] is not
  /// permitted; callers omit it to target every provisioned student account.
  Future<({int resetCount, int skippedCount, int failedCount})>
  resetStudentPasswords({String? studentId, required String temporaryPassword});

  /// Old Student Registration (audit §B.8): attach a legacy exam-history note.
  Future<void> setLegacyHistory({required String id, required String note});

  Future<void> deleteStudent(String id);
}
