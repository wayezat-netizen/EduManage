/// Phase-2 (real backend) [StudentRepository] — dormant until Supabase Auth +
/// the students table/RLS are wired. The Phase-1 app uses
/// [MockStudentRepository] instead (see `student_providers.dart`). Kept behind
/// the same interface so the swap is a one-line provider change.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../domain/entities/student.dart';
import '../../../domain/repositories/student_repository.dart';

class SupabaseStudentRepository implements StudentRepository {
  SupabaseStudentRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<List<Student>> getStudents() async {
    final rows = await _client
        .from('students')
        .select('*, classes(name), sections(name)')
        .order('full_name');

    return (rows as List<dynamic>).map((row) {
      final map = row as Map<String, dynamic>;
      return Student(
        id: map['id'] as String,
        fullName: map['full_name'] as String,
        rollNumber: map['roll_number'] as String?,
        classId: map['class_id'] as String?,
        className: (map['classes'] as Map<String, dynamic>?)?['name'] as String?,
        sectionId: map['class_section_id'] as String?,
        sectionName:
            (map['sections'] as Map<String, dynamic>?)?['name'] as String?,
        gender: map['gender'] as String?,
        dateOfBirth: map['date_of_birth'] != null
            ? DateTime.parse(map['date_of_birth'] as String)
            : null,
        status: map['status'] as String,
        fatherName: map['father_name'] as String?,
        guardianPhone: map['guardian_phone'] as String?,
      );
    }).toList();
  }

  Map<String, dynamic> _payload(StudentInput input) => {
        'full_name': input.fullName,
        'first_name': input.firstName,
        'last_name': input.lastName,
        'b_form_cnic': input.bFormCnic,
        'nationality': input.nationality,
        'email': input.email,
        'roll_number': input.rollNumber,
        'registration_number': input.registrationNumber,
        'class_id': input.classId,
        'class_section_id': input.sectionId,
        'gender': input.gender,
        'date_of_birth': input.dateOfBirth?.toIso8601String().split('T').first,
        'admission_date': input.admissionDate?.toIso8601String().split('T').first,
        'entry_test_date': input.entryTestDate?.toIso8601String().split('T').first,
        'entry_test_result': input.entryTestResult,
        'marks_percent': input.marksPercent,
        'has_scholarship': input.hasScholarship,
        'is_hostel_student': input.isHostelStudent,
        'father_name': input.fatherName,
        'father_cnic': input.fatherCnic,
        'father_job': input.fatherJob,
        'mother_name': input.motherName,
        'mother_job': input.motherJob,
        'guardian_phone': input.guardianPhone,
      };

  @override
  Future<void> addStudent(StudentInput input) async {
    final school = await _client.from('schools').select('id').limit(1).single();
    await _client.from('students').insert({
      'school_id': school['id'],
      ..._payload(input),
      'status': 'active',
    });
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

  @override
  Future<void> setStatus({
    required String id,
    required String status,
    String? expulsionReason,
    String? freezeReason,
    int? graduationYear,
  }) async {
    await _client.from('students').update({
      'status': status,
      'expulsion_reason': expulsionReason,
      'freeze_reason': freezeReason,
      'graduation_year': graduationYear,
    }).eq('id', id);
  }

  @override
  Future<void> setCredentials({required String id, String? username}) async {
    await _client
        .from('students')
        .update({'username': username, 'credential_set': true}).eq('id', id);
  }

  @override
  Future<void> setLegacyHistory({
    required String id,
    required String note,
  }) async {
    await _client
        .from('students')
        .update({'legacy_history_note': note}).eq('id', id);
  }

  @override
  Future<void> deleteStudent(String id) async {
    await _client.from('students').delete().eq('id', id);
  }
}
