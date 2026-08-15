library;

import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/assessment_item.dart';
import '../../domain/repositories/assessment_repository.dart';

class SupabaseAssessmentRepository implements AssessmentRepository {
  SupabaseAssessmentRepository(this._client);
  final SupabaseClient _client;

  AssessmentItem _map(Map<String, dynamic> row) => AssessmentItem(
    id: row['id'] as String,
    teacherId: row['teacher_id'] as String,
    classId: row['class_id'] as String,
    className: row['class_name'] as String,
    subjectName: row['subject_name'] as String,
    termId: row['term_id'] as String,
    termName: row['term_name'] as String,
    kind: AssessmentKind.fromValue(row['kind'] as String),
    title: row['title'] as String,
    description: row['description'] as String?,
    maxMarks: (row['max_marks'] as num).toDouble(),
    dueDate: row['due_date'] == null
        ? null
        : DateTime.parse(row['due_date'] as String),
    createdAt: DateTime.parse(row['created_at'] as String),
  );

  Future<String> _schoolId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Sign in to create assessments.');
    final profile = await _client
        .from('profiles')
        .select('school_id')
        .eq('id', userId)
        .single();
    return profile['school_id'] as String;
  }

  @override
  Future<Either<Failure, List<AssessmentItem>>> fetchForTeacher(
    String teacherId,
  ) => guard(() async {
    final rows = await _client
        .from('assessment_items')
        .select()
        .eq('teacher_id', teacherId)
        .isFilter('deleted_at', null)
        .order('created_at', ascending: false);
    return rows.map(_map).toList();
  });

  @override
  Future<Either<Failure, AssessmentItem>> create({
    required String teacherId,
    required String classId,
    required String className,
    required String subjectName,
    required String termId,
    required String termName,
    required AssessmentKind kind,
    required String title,
    String? description,
    required double maxMarks,
    DateTime? dueDate,
  }) => guard(() async {
    if (title.trim().isEmpty) {
      throw StateError('Title is required.');
    }
    if (maxMarks <= 0) {
      throw StateError('Maximum marks must be greater than zero.');
    }
    final row = await _client
        .from('assessment_items')
        .insert({
          'school_id': await _schoolId(),
          'teacher_id': teacherId,
          'class_id': classId,
          'class_name': className,
          'subject_name': subjectName,
          'term_id': termId,
          'term_name': termName,
          'kind': kind.value,
           'component_type': kind.value,
          'title': title.trim(),
          'description': description?.trim().isEmpty ?? true
              ? null
              : description!.trim(),
          'max_marks': maxMarks,
          'due_date': dueDate == null
              ? null
              : DateTime(
                  dueDate.year,
                  dueDate.month,
                  dueDate.day,
                ).toIso8601String(),
        })
        .select()
        .single();
    return _map(row);
  });

  @override
  Future<Either<Failure, Unit>> delete(String id) => guard(() async {
    await _client
        .from('assessment_items')
        .update({'deleted_at': DateTime.now().toIso8601String()})
        .eq('id', id);
    return unit;
  });
}
