/// Phase-1 in-memory [MarkRepository]. Seeded marks for the mid-term exams;
/// [fetchGrid] returns one row per student in the class (blank if unmarked).
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../../domain/entities/mark.dart';
import '../../../domain/repositories/mark_repository.dart';
import 'mock_exam_data.dart';

class InMemoryMarkRepository implements MarkRepository {
  InMemoryMarkRepository() : _marks = seedMarks().toList();

  final List<Mark> _marks;

  @override
  Future<Either<Failure, List<Mark>>> fetchGrid({
    required String examId,
    required String classId,
    required String subjectId,
  }) async {
    final existing = {
      for (final m in _marks)
        if (m.examId == examId && m.subjectId == subjectId) m.studentId: m,
    };
    final students = roster.seedRosters()[classId] ?? const [];
    return Right([
      for (final st in students)
        existing[st.studentId] ??
            Mark(
              examId: examId,
              studentId: st.studentId,
              studentName: st.studentName,
              subjectId: subjectId,
            ),
    ]);
  }

  @override
  Future<Either<Failure, List<Mark>>> fetchExamMarks(String examId) async =>
      Right(_marks.where((m) => m.examId == examId).toList());

  @override
  Future<Either<Failure, Unit>> saveMarks(List<Mark> marks) async {
    for (final m in marks) {
      _marks.removeWhere(
        (x) =>
            x.examId == m.examId &&
            x.studentId == m.studentId &&
            x.subjectId == m.subjectId,
      );
      // Only persist entered marks (a blank clears any previous value).
      if (m.marksObtained != null) _marks.add(m);
    }
    return const Right(unit);
  }
}
