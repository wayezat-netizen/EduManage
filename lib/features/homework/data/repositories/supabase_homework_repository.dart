import 'dart:typed_data';
import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/homework_item.dart';
import '../../domain/entities/homework_submission.dart';
import '../../domain/repositories/homework_repository.dart';

class SupabaseHomeworkRepository implements HomeworkRepository {
  SupabaseHomeworkRepository(this._client);
  final SupabaseClient _client;

  // Private bucket jahan PDFs store hoti hain.
  static const _bucket = 'documents';

  Future<String> _getSchoolId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('No authenticated user found.');
    final rows = await _client
        .from('profiles')
        .select('school_id')
        .eq('id', userId)
        .limit(1);
    if (rows.isEmpty) throw StateError('User profile not found.');
    return rows.first['school_id'] as String;
  }

  HomeworkItem _mapHomework(Map<String, dynamic> r) {
    return HomeworkItem(
      id: r['id'] as String,
      teacherId: r['teacher_id'] as String,
      classId: r['class_id'] as String,
      className: r['class_name'] as String,
      subjectName: r['subject_name'] as String,
      title: r['title'] as String,
      description: r['description'] as String,
      dueDate: DateTime.parse(r['due_date'] as String),
      assignedAt: DateTime.parse(r['assigned_at'] as String),
      attachmentName: r['attachment_name'] as String?,
      attachmentPath: r['attachment_path'] as String?,
    );
  }

  HomeworkSubmission _mapSubmission(Map<String, dynamic> r) {
    return HomeworkSubmission(
      id: r['id'] as String,
      homeworkId: r['homework_id'] as String,
      studentId: r['student_id'] as String,
      studentName: r['student_name'] as String,
      fileName: r['file_name'] as String,
      submittedAt: DateTime.parse(r['submitted_at'] as String),
      dueDate: DateTime.parse(r['due_date'] as String),
    );
  }

  @override
  Future<Either<Failure, List<HomeworkItem>>> fetchForClass(String classId) => guard(() async {
    final rows = await _client
        .from('homework')
        .select()
        .eq('class_id', classId)
        .isFilter('deleted_at', null)
        .order('assigned_at', ascending: false);
    return rows.map(_mapHomework).toList();
  });

  @override
  Future<Either<Failure, List<HomeworkItem>>> fetchAllAssignedByTeacher(String teacherId) => guard(() async {
    final rows = await _client
        .from('homework')
        .select()
        .eq('teacher_id', teacherId)
        .isFilter('deleted_at', null)
        .order('assigned_at', ascending: false);
    return rows.map(_mapHomework).toList();
  });

  @override
  Future<Either<Failure, HomeworkItem>> assign({
    required String teacherId,
    required String classId,
    required String className,
    required String subjectName,
    required String title,
    required String description,
    required DateTime dueDate,
    String? attachmentName,
    Uint8List? attachmentBytes,
  }) => guard(() async {
    final schoolId = await _getSchoolId();

    // Agar PDF di gayi hai to poori file bucket mein upload karo.
    // Path: <schoolId>/homework/<timestamp>_<filename>
    String? attachmentPath;
    if (attachmentBytes != null && attachmentName != null && attachmentName.isNotEmpty) {
      final safeName = attachmentName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final path = '$schoolId/homework/${DateTime.now().millisecondsSinceEpoch}_$safeName';
      await _client.storage.from(_bucket).uploadBinary(
            path,
            attachmentBytes,
            fileOptions: const FileOptions(upsert: true),
          );
      attachmentPath = path;
    }

    final row = await _client.from('homework').insert({
      'school_id': schoolId,
      'teacher_id': teacherId,
      'class_id': classId,
      'class_name': className,
      'subject_name': subjectName,
      'title': title,
      'description': description,
      'due_date': dueDate.toIso8601String(),
      'assigned_at': DateTime.now().toIso8601String(),
      'attachment_name': attachmentName,
      'attachment_path': attachmentPath,
    }).select().single();
    return _mapHomework(row);
  });

  @override
  Future<Either<Failure, List<HomeworkSubmission>>> submissionsFor(String homeworkId) => guard(() async {
    final rows = await _client
        .from('homework_submissions')
        .select()
        .eq('homework_id', homeworkId)
        .isFilter('deleted_at', null);
    return rows.map(_mapSubmission).toList();
  });

  @override
  Future<Either<Failure, HomeworkSubmission>> submit({
    required String homeworkId,
    required String studentId,
    required String studentName,
    required String fileName,
    required DateTime dueDate,
  }) => guard(() async {
    final schoolId = await _getSchoolId();
    final row = await _client.from('homework_submissions').upsert({
      'school_id': schoolId,
      'homework_id': homeworkId,
      'student_id': studentId,
      'student_name': studentName,
      'file_name': fileName,
      'submitted_at': DateTime.now().toIso8601String(),
      'due_date': dueDate.toIso8601String(),
    }).select().single();
    return _mapSubmission(row);
  });

  @override
  Future<Either<Failure, bool>> hasSubmitted(String homeworkId, String studentId) => guard(() async {
    final rows = await _client
        .from('homework_submissions')
        .select('id')
        .eq('homework_id', homeworkId)
        .eq('student_id', studentId)
        .isFilter('deleted_at', null);
    return rows.isNotEmpty;
  });
}