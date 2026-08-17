/// Phase-1 in-memory [ExamRepository] — seeded exams derived from the shared
/// roster; "Start Term" generates new per-class exams. No backend.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/id_sequence.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../../domain/entities/exam.dart';
import '../../../domain/repositories/exam_repository.dart';
import '../../persistence/exam_json.dart';
import 'mock_exam_data.dart';

class InMemoryExamRepository implements ExamRepository {
  InMemoryExamRepository() {
    // Exams created by "Start Term" / "Add Board Exam" are now durable — they
    // used to disappear on restart, taking every mark entered against them out
    // of reach.
    if (_store.isEmpty) {
      _exams = seedExams().toList();
      _store.putAll(_exams);
    } else {
      _exams = _store.readAll();
    }
    // Exam ids carry the counter in their LAST segment
    // (`exam-<classId>-<n>` / `exam-<curriculum>-<n>`), so scan trailing
    // numbers rather than a fixed prefix.
    _seq = highestTrailingSequence(_exams.map((e) => e.id), floor: 100);
  }

  final _store = JsonBoxStore<Exam>(
    HiveBoxes.exams,
    encode: examToJson,
    decode: examFromJson,
    idOf: (e) => e.id,
  );

  late final List<Exam> _exams;
  late int _seq;

  @override
  Future<Either<Failure, List<Exam>>> fetchExams(String curriculumType) async =>
      Right(_exams.where((e) => e.curriculumType == curriculumType).toList());

  @override
  Future<Either<Failure, List<Exam>>> startTerm({
    required String curriculumType,
    required String termName,
  }) async {
    final classes = roster.seedClasses.where(
      (c) => c.curriculumType == curriculumType,
    );
    final created = <Exam>[];
    for (final c in classes) {
      final already = _exams.any(
        (e) => e.classId == c.id && e.termName == termName,
      );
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
          heldOn: DateTime.now(),
        ),
      );
    }
    if (created.isEmpty) {
      return Left(
        ValidationFailure('Every class already has a $termName exam.'),
      );
    }
    _exams.addAll(created);
    persistInBackground(_store.putAll(created), '${created.length} exams');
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
      heldOn: DateTime.now(),
      boardGroupId: boardGroupId,
      examType: examType,
    );
    _exams.add(exam);
    persistInBackground(_store.put(exam), 'exam ${exam.id}');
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
