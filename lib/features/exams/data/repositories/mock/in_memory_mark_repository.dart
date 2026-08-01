/// Phase-1 in-memory [MarkRepository]. Seeded marks for the mid-term exams;
/// [fetchGrid] returns one row per student in the class (blank if unmarked).
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../../domain/entities/mark.dart';
import '../../../domain/repositories/mark_repository.dart';
import '../../persistence/exam_json.dart';
import 'mock_exam_data.dart';

class InMemoryMarkRepository implements MarkRepository {
  InMemoryMarkRepository() : _marks = seedMarks().toList() {
    // Entered marks are now durable. A teacher who filled in a whole exam's
    // grid, saw "Marks saved." and restarted the app previously came back to an
    // empty grid — the single most damaging thing this module could do.
    //
    // Stored one list per exam: that is how the grid is read and written, so a
    // save touches exactly the exams that changed.
    for (final entry in _store.readAll().entries) {
      _marks
        ..removeWhere((m) => m.examId == entry.key)
        ..addAll(entry.value);
    }
  }

  final _store = JsonListStore<Mark>(
    HiveBoxes.examResults,
    encode: markToJson,
    decode: markFromJson,
  );

  final List<Mark> _marks;

  /// Rewrite the stored list for each exam touched by a save.
  void _persistExams(Set<String> examIds) {
    for (final examId in examIds) {
      persistInBackground(
        _store.put(examId, _marks.where((m) => m.examId == examId).toList()),
        'marks for $examId',
      );
    }
  }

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

  double _generateMark(String studentId, String subjectId, double maxMarks) {
    final seed = (studentId + subjectId).codeUnits.fold<int>(0, (a, b) => a + b);
    final pct = 35 + (seed % 60); // 35..94
    return (pct / 100 * maxMarks).roundToDouble();
  }

  @override
  Future<Either<Failure, List<Mark>>> fetchExamMarks(String examId) async {
    final examMatches = seedExams().where((e) => e.id == examId);
    if (examMatches.isNotEmpty) {
      final exam = examMatches.first;
      final students = roster.seedRosters()[exam.classId] ?? const [];
      for (final st in students) {
        for (final subj in exam.subjects) {
          final hasMark = _marks.any((m) =>
              m.examId == examId &&
              m.studentId == st.studentId &&
              m.subjectId == subj.subjectId);
          if (!hasMark) {
            _marks.add(Mark(
              examId: examId,
              studentId: st.studentId,
              studentName: st.studentName,
              subjectId: subj.subjectId,
              marksObtained: _generateMark(st.studentId, subj.subjectId, subj.maxMarks),
            ));
          }
        }
      }
    }
    return Right(_marks.where((m) => m.examId == examId).toList());
  }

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
    _persistExams({for (final m in marks) m.examId});
    return const Right(unit);
  }
}
