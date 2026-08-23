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

  /// A text column, whatever shape it arrives in.
  ///
  /// Every one of these was a bare `as String`. Only some of the columns are
  /// NOT NULL live — a single row with a null `term_id` (the live database has
  /// one) made the cast throw, and because the whole list is mapped in one
  /// pass that took down the entire Quizzes & Assignments screen rather than
  /// dropping the one bad row. A gap must read as a blank, never as an error.
  static String _str(Object? value, [String fallback = '']) => switch (value) {
    null => fallback,
    String s => s,
    _ => '$value',
  };

  AssessmentItem _map(Map<String, dynamic> row) => AssessmentItem(
    id: _str(row['id']),
    teacherId: _str(row['teacher_id']),
    classId: _str(row['class_id']),
    className: _str(row['class_name']),
    subjectName: _str(row['subject_name']),
    termId: _str(row['term_id']),
    termName: _str(row['term_name']),
    // `kind` and the older `component_type` hold the same value; fall back so a
    // row written before `kind` existed still reads.
    kind: AssessmentKind.fromValue(
      _str(row['kind'] ?? row['component_type'], AssessmentKind.quiz.value),
    ),
    title: _str(row['title']),
    description: row['description'] as String?,
    maxMarks: (row['max_marks'] as num?)?.toDouble() ?? 0,
    dueDate: DateTime.tryParse(_str(row['due_date'])),
    createdAt: DateTime.tryParse(_str(row['created_at'])) ?? DateTime.now(),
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
  Future<Either<Failure, List<AssessmentItem>>> fetchForClass(String classId) =>
      guard(() async {
        if (classId.trim().isEmpty) return const <AssessmentItem>[];
        final rows = await _client
            .from('assessment_items')
            .select()
            .eq('class_id', classId)
            .isFilter('deleted_at', null)
            .order('due_date', ascending: true)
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
