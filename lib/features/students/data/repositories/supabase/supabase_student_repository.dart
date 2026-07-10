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
        sectionName: (map['sections'] as Map<String, dynamic>?)?['name'] as String?,
        gender: map['gender'] as String?,
        dateOfBirth: map['date_of_birth'] != null
            ? DateTime.parse(map['date_of_birth'] as String)
            : null,
        status: map['status'] as String,
        guardianName: map['guardian_name'] as String?,
        guardianPhone: map['guardian_phone'] as String?,
      );
    }).toList();
  }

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
    final school = await _client.from('schools').select('id').limit(1).single();
    await _client.from('students').insert({
      'school_id': school['id'],
      'full_name': fullName,
      'roll_number': rollNumber,
      'class_id': classId,
      'class_section_id': sectionId,
      'gender': gender,
      'date_of_birth': dateOfBirth?.toIso8601String().split('T').first,
      'guardian_name': guardianName,
      'guardian_phone': guardianPhone,
      'status': 'active',
    });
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
    await _client.from('students').update({
      'full_name': fullName,
      'roll_number': rollNumber,
      'class_id': classId,
      'class_section_id': sectionId,
      'gender': gender,
      'date_of_birth': dateOfBirth?.toIso8601String().split('T').first,
      'guardian_name': guardianName,
      'guardian_phone': guardianPhone,
      'status': status,
    }).eq('id', id);
  }

  @override
  Future<void> deleteStudent(String id) async {
    await _client.from('students').delete().eq('id', id);
  }
}
