library;

import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/class_performance_record.dart';
import '../../domain/repositories/class_performance_repository.dart';

class SupabaseClassPerformanceRepository implements ClassPerformanceRepository {
  SupabaseClassPerformanceRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Either<Failure, List<ClassPerformanceRecord>>> fetchMonthlyReport({
    required String sectionId,
    required DateTime month,
    String? termName,
  }) => guard(() async {
    final monthStart = DateTime(month.year, month.month, 1)
        .toIso8601String()
        .substring(0, 10);
    final rows = await _client.rpc(
      'class_monthly_performance',
      params: {
        'p_section_id': sectionId,
        'p_month': monthStart,
        'p_term_name': termName,
      },
    );
    return [
      for (final raw in rows as List)
        _map(Map<String, dynamic>.from(raw as Map)),
    ];
  });

  ClassPerformanceRecord _map(Map<String, dynamic> row) =>
      ClassPerformanceRecord(
        studentId: row['student_id'] as String,
        rollNo: row['roll_no']?.toString() ?? '—',
        studentName: row['student_name'] as String? ?? '—',
        curriculumType: row['curriculum_type'] as String? ?? 'middle',
        subjectId: row['subject_id'] as String? ?? '',
        subjectName: row['subject_name'] as String? ?? 'No marks entered',
        marksObtained: (row['marks_obtained'] as num?)?.toDouble(),
        maxMarks: (row['max_marks'] as num?)?.toDouble() ?? 100,
        monthlyAbsentDays: (row['monthly_absent_days'] as num?)?.toInt() ?? 0,
        termAbsentDays: (row['term_absent_days'] as num?)?.toInt() ?? 0,
      );
}
