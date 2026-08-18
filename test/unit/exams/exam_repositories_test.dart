import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import 'package:edumanage/features/exams/data/repositories/mock/in_memory_exam_repository.dart';
import 'package:edumanage/features/exams/data/repositories/mock/in_memory_mark_repository.dart';
import 'package:edumanage/features/exams/data/repositories/mock/mock_exam_data.dart';
import 'package:edumanage/features/exams/domain/entities/exam_result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

void main() {
  // Exams and entered marks are now persisted to Hive boxes; a clean set per
  // case keeps created exams and saved marks from leaking between them.
  useHiveTestBoxes();

  group('gradeFor', () {
    test('maps percentages to the grade scale', () {
      // Scale per exam_result.dart: A+ ≥90, A ≥80, B+ ≥70, B ≥60, C ≥50,
      // D ≥40, R (reappear) <40.
      expect(gradeFor(95, CurriculumType.middle), 'A+');
      expect(gradeFor(85, CurriculumType.middle), 'A');
      expect(gradeFor(72, CurriculumType.middle), 'B+');
      expect(gradeFor(65, CurriculumType.middle), 'B');
      expect(gradeFor(55, CurriculumType.middle), 'C');
      expect(gradeFor(45, CurriculumType.middle), 'D');
      expect(gradeFor(30, CurriculumType.middle), 'R');
    });
  });

  group('StudentExamResult', () {
    test('aggregates totals, percentage, grade and pass/fail', () {
      const r = StudentExamResult(
        studentId: 's1',
        studentName: 'A',
        scores: [
          SubjectScore(subjectName: 'Eng', maxMarks: 100, obtained: 80),
          SubjectScore(subjectName: 'Math', maxMarks: 100, obtained: 60),
        ],
      );
      expect(r.obtainedTotal, 140);
      expect(r.maxTotal, 200);
      expect(r.percentage, closeTo(70, 1e-6));
      expect(r.grade, 'B+'); // 70% sits at the B+ boundary
      expect(r.passed, isTrue);
    });

    test('a failed subject fails the overall result', () {
      const r = StudentExamResult(
        studentId: 's1',
        studentName: 'A',
        scores: [
          SubjectScore(subjectName: 'Eng', maxMarks: 100, obtained: 90),
          SubjectScore(subjectName: 'Math', maxMarks: 100, obtained: 20),
        ],
      );
      expect(r.percentage, closeTo(55, 1e-6)); // aggregate above pass mark…
      expect(r.passed, isFalse); // …but one subject failed
    });
  });

  group('InMemoryExamRepository', () {
    test('fetchExams returns only that curriculum, Mid + Final per class',
        () async {
      final repo = InMemoryExamRepository();
      final junior =
          (await repo.fetchExams(CurriculumType.junior)).getOrElse((_) => []);
      final juniorClasses = roster.seedClasses
          .where((c) => c.curriculumType == CurriculumType.junior)
          .length;
      expect(junior, isNotEmpty);
      // The seed creates one Mid Term and one Final Term exam per class.
      expect(junior.length, juniorClasses * 2);
      expect(
        junior.every((e) => e.curriculumType == CurriculumType.junior),
        isTrue,
      );
    });

    test('startTerm creates one exam per class, and rejects duplicates',
        () async {
      final repo = InMemoryExamRepository();
      final created = (await repo.startTerm(
        curriculumType: CurriculumType.junior,
        termName: 'Term 2',
      ))
          .getOrElse((f) => throw StateError(f.message));
      final juniorClasses = roster.seedClasses
          .where((c) => c.curriculumType == CurriculumType.junior)
          .length;
      expect(created.length, juniorClasses);
      expect(created.every((e) => e.termName == 'Term 2'), isTrue);

      // Second call for the same term → all classes already have it → Failure.
      final again = await repo.startTerm(
        curriculumType: CurriculumType.junior,
        termName: 'Term 2',
      );
      expect(again.isLeft(), isTrue);
    });

    test('examForStudent resolves the student\'s own class exam', () async {
      final repo = InMemoryExamRepository();
      final exam =
          (await repo.examForStudent('std-02')).getOrElse((f) => throw f);
      expect(exam, isNotNull);
      expect(exam!.classId, 'g-class-6'); // the seeded student's class
    });
  });

  group('InMemoryMarkRepository', () {
    test('fetchGrid returns one row per student in the class', () async {
      final repo = InMemoryMarkRepository();
      final grid = (await repo.fetchGrid(
        examId: 'exam-g-class-6-mid',
        classId: 'g-class-6',
        subjectId: 'english',
      ))
          .getOrElse((_) => []);
      final classSize = roster.seedRosters()['g-class-6']!.length;
      expect(grid.length, classSize);
      expect(grid.every((m) => m.marksObtained != null), isTrue); // seeded
    });

    test('saveMarks persists an edited mark', () async {
      final repo = InMemoryMarkRepository();
      final grid = (await repo.fetchGrid(
        examId: 'exam-g-class-6-mid',
        classId: 'g-class-6',
        subjectId: 'english',
      ))
          .getOrElse((_) => []);
      final edited = grid.first.copyWith(marksObtained: 99);
      await repo.saveMarks([edited]);

      final reloaded = (await repo.fetchExamMarks('exam-g-class-6-mid'))
          .getOrElse((_) => [])
          .firstWhere(
            (m) => m.studentId == edited.studentId && m.subjectId == 'english',
          );
      expect(reloaded.marksObtained, 99);
    });
  });

  group('exam seed consistency with the shared roster', () {
    final classIds = {for (final c in roster.seedClasses) c.id};
    final studentIds = {
      for (final list in roster.seedRosters().values)
        for (final s in list) s.studentId,
    };

    test('every seeded exam targets a real roster class', () {
      for (final e in seedExams()) {
        expect(classIds.contains(e.classId), isTrue, reason: e.id);
      }
    });

    test('every seeded mark references a roster student, within range', () {
      for (final m in seedMarks()) {
        expect(studentIds.contains(m.studentId), isTrue);
        expect(m.marksObtained, isNotNull);
        expect(m.marksObtained! >= 0 && m.marksObtained! <= 100, isTrue);
      }
    });

    test('every curriculum system has at least one class', () {
      for (final curr in [
        CurriculumType.junior,
        CurriculumType.middle,
        CurriculumType.board,
        CurriculumType.cambridge,
      ]) {
        expect(
          roster.seedClasses.any((c) => c.curriculumType == curr),
          isTrue,
          reason: 'no class for $curr',
        );
      }
    });
  });
}
