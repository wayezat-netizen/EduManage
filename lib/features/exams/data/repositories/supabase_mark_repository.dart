import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/mark.dart';
import '../../domain/repositories/mark_repository.dart';

class SupabaseMarkRepository implements MarkRepository {
  SupabaseMarkRepository(this._client);
  final SupabaseClient _client;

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

  @override
  Future<Either<Failure, List<Mark>>> fetchGrid({
    required String examId,
    required String classId,
    required String subjectId,
  }) => guard(() async {
    final students = await _client
        .from('students')
        .select('id, full_name')
        // Live data exists in both placement shapes: newer rows use
        // `section_id`, while earlier admissions stored the roster-unit id in
        // `class_id`. Treat either as this exam's class so an existing student
        // never disappears from Marks Entry.
        .or('section_id.eq.$classId,class_id.eq.$classId')
        .isFilter('deleted_at', null)
        .order('roll_no');

    final existingMarks = await _client
        .from('results')
        .select()
        .eq('exam_id', examId)
        .eq('subject_id', subjectId)
        .isFilter('deleted_at', null);

    final marked = {
      for (final m in existingMarks) m['student_id'] as String: m
    };

    return [
      for (final s in students)
        Mark(
          examId: examId,
          studentId: s['id'] as String,
          studentName: s['full_name'] as String? ?? '—',
          subjectId: subjectId,
          marksObtained: marked[s['id']]?['marks_obtained'] != null
              ? (marked[s['id']]!['marks_obtained'] as num).toDouble()
              : null,
        )
    ];
  });

  @override
  Future<Either<Failure, List<Mark>>> fetchExamMarks(String examId) => guard(() async {
    final rows = await _client
        .from('results')
        .select('*, students(full_name)')
        .eq('exam_id', examId)
        .isFilter('deleted_at', null);

    return rows.map((r) {
      final student = r['students'] as Map<String, dynamic>?;
      return Mark(
        examId: r['exam_id'] as String,
        studentId: r['student_id'] as String,
        studentName: student?['full_name'] as String? ?? r['student_name'] as String? ?? '—',
        subjectId: r['subject_id'] as String,
        marksObtained: r['marks_obtained'] != null
            ? (r['marks_obtained'] as num).toDouble()
            : null,
      );
    }).toList();
  });

  @override
  Future<Either<Failure, Unit>> saveMarks(List<Mark> marks) => guard(() async {
    if (marks.isEmpty) return unit;
    final schoolId = await _getSchoolId();

    final rows = [
      for (final m in marks)
        {
          'school_id': schoolId,
          'exam_id': m.examId,
          'student_id': m.studentId,
          'student_name': m.studentName,
          'subject_id': m.subjectId,
          'marks_obtained': m.marksObtained,
        }
    ];

    await _client.from('results').upsert(
      rows,
      onConflict: 'exam_id,student_id,subject_id',
    );
    return unit;
  });
}
