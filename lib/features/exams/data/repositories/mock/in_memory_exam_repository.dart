/// Phase-1 in-memory [ExamRepository] — seeded exams derived from the shared
/// roster; "Start Term" generates new per-class exams. No backend.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../../domain/entities/exam.dart';
import '../../../domain/repositories/exam_repository.dart';
import 'mock_exam_data.dart';

class InMemoryExamRepository implements ExamRepository {
  InMemoryExamRepository() : _exams = seedExams().toList();

  final List<Exam> _exams;
  var _seq = 100;

  @override
  Future<Either<Failure, List<Exam>>> fetchExams(String curriculumType) async =>
      Right(
        _exams.where((e) => e.curriculumType == curriculumType).toList(),
      );

  @override
  Future<Either<Failure, List<Exam>>> startTerm({
    required String curriculumType,
    required String termName,
  }) async {
    final classes =
        roster.seedClasses.where((c) => c.curriculumType == curriculumType);
    final created = <Exam>[];
    for (final c in classes) {
      final already =
          _exams.any((e) => e.classId == c.id && e.termName == termName);
      if (already) continue;
      _seq++;
      created.add(
        Exam(
          id: 'exam-${c.id}-$_seq',
          schoolId: 'demo-school',
          curriculumType: curriculumType,
          classId: c.id,
          className: c.name,
          termName: termName,
          name: '$termName Examination',
          subjects: seedSubjects(curriculumType),
        ),
      );
    }
    if (created.isEmpty) {
      return Left(
        ValidationFailure('Every class already has a $termName exam.'),
      );
    }
    _exams.addAll(created);
    return Right(created);
  }

  @override
  Future<Either<Failure, Exam>> createExam({
    required String curriculumType,
    required String classId,
    required String className,
    required String termName,
    required String name,
    required List<ExamSubject> subjects,
    String? boardGroupId,
    String? examType,
  }) async {
    _seq++;
    final exam = Exam(
      id: 'exam-$curriculumType-$_seq',
      schoolId: 'demo-school',
      curriculumType: curriculumType,
      classId: classId,
      className: className,
      termName: termName,
      name: name,
      subjects: subjects,
      boardGroupId: boardGroupId,
      examType: examType,
    );
    _exams.add(exam);
    return Right(exam);
  }

  @override
  Future<Either<Failure, Exam?>> examForStudent(String studentId) async {
    final classId = classIdForStudent(studentId);
    if (classId == null) return const Right(null);
    final matches = _exams.where((e) => e.classId == classId).toList();
    return Right(matches.isEmpty ? null : matches.first);
  }
}
