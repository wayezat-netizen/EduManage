library;

import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/test_submission.dart';
import '../../domain/repositories/test_submission_repository.dart';

class SupabaseTestSubmissionRepository implements TestSubmissionRepository {
  SupabaseTestSubmissionRepository(this._client);

  final SupabaseClient _client;
  static const _bucket = 'test-submissions';

  TestSubmission _map(Map<String, dynamic> row) => TestSubmission(
    id: row['id'] as String,
    studentId: row['student_id'] as String,
    studentName: row['student_name'] as String,
    classId: row['class_id'] as String,
    className: row['class_name'] as String,
    subjectName: row['subject_name'] as String,
    fileName: row['file_name'] as String,
    submittedAt: DateTime.parse(row['submitted_at'] as String),
    status: row['status'] as String? ?? 'submitted',
    marksObtained: (row['marks_obtained'] as num?)?.toDouble(),
    maxMarks: (row['max_marks'] as num?)?.toDouble() ?? 100,
    remarks: row['remarks'] as String?,
    gradedAt: row['graded_at'] == null
        ? null
        : DateTime.parse(row['graded_at'] as String),
  );

  Future<String> _schoolId() async {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Your session has expired. Please sign in again.');
    final row = await _client.from('profiles').select('school_id').eq('id', id).single();
    return row['school_id'] as String;
  }

  @override
  Future<Either<Failure, Unit>> submit({
    required String studentId,
    required String studentName,
    required String classId,
    required String className,
    required String subjectName,
    required String fileName,
    Uint8List? fileBytes,
  }) => guard(() async {
    String? path;
    if (fileBytes != null && fileBytes.isNotEmpty) {
      final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw StateError('Your session has expired. Please sign in again.');
      path = '$userId/${DateTime.now().millisecondsSinceEpoch}_$safeName';
      await _client.storage.from(_bucket).uploadBinary(path, fileBytes);
    }
    await _client.from('test_submissions').insert({
      'school_id': await _schoolId(),
      'student_id': studentId,
      'student_name': studentName,
      'class_id': classId,
      'class_name': className,
      'subject_name': subjectName,
      'file_name': fileName,
      'file_path': path,
    });
    return unit;
  });

  @override
  Future<Either<Failure, List<TestSubmission>>> fetchAll() => guard(() async {
    final rows = await _client.from('test_submissions').select().order('submitted_at', ascending: false);
    return rows.map<TestSubmission>(_map).toList();
  });

  @override
  Future<Either<Failure, List<TestSubmission>>> fetchForStudent(String studentId) => guard(() async {
    final rows = await _client.from('test_submissions').select().eq('student_id', studentId).order('submitted_at', ascending: false);
    return rows.map<TestSubmission>(_map).toList();
  });

  @override
  Future<Either<Failure, Unit>> grade({
    required String submissionId,
    required double marksObtained,
    required String remarks,
  }) => guard(() async {
    if (marksObtained < 0 || marksObtained > 100) {
      throw StateError('Marks must be between 0 and 100.');
    }
    await _client.from('test_submissions').update({
      'status': 'graded',
      'marks_obtained': marksObtained,
      'remarks': remarks.trim().isEmpty ? null : remarks.trim(),
      'graded_at': DateTime.now().toIso8601String(),
      'graded_by': _client.auth.currentUser?.id,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', submissionId);
    return unit;
  });
}
