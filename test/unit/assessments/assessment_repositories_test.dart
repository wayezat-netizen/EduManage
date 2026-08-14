import 'package:edumanage/features/assessments/data/repositories/mock/in_memory_assessment_repository.dart';
import 'package:edumanage/features/assessments/data/repositories/mock/in_memory_assessment_weightage_repository.dart';
import 'package:edumanage/features/assessments/domain/entities/assessment_item.dart';
import 'package:edumanage/features/assessments/domain/entities/assessment_weightage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

void main() {
  useHiveTestBoxes();

  group('assessment management', () {
    test(
      'a teacher can create an unlimited sequence of quizzes and assignments',
      () async {
        final repo = InMemoryAssessmentRepository();
        for (var index = 0; index < 12; index++) {
          final result = await repo.create(
            teacherId: 'teacher-1',
            classId: 'class-1',
            className: 'Class 1',
            subjectName: 'English',
            termId: 'term-1',
            termName: 'Term 1',
            kind: index.isEven
                ? AssessmentKind.quiz
                : AssessmentKind.assignment,
            title: 'Assessment ${index + 1}',
            maxMarks: 10,
          );
          expect(result.isRight(), isTrue);
        }

        final items = (await repo.fetchForTeacher(
          'teacher-1',
        )).getOrElse((failure) => throw StateError(failure.message));
        expect(items, hasLength(12));
        expect(
          items.where((item) => item.kind == AssessmentKind.quiz),
          hasLength(6),
        );
        expect(
          items.where((item) => item.kind == AssessmentKind.assignment),
          hasLength(6),
        );
      },
    );

    test(
      'weightages reject an invalid total and accept exactly 100 percent',
      () async {
        final repo = InMemoryAssessmentWeightageRepository();
        final invalid = await repo.save(
          AssessmentWeightage(
            quizzes: 20,
            assignments: 10,
            terms: 60,
            updatedAt: DateTime.now(),
          ),
        );
        expect(invalid.isLeft(), isTrue);

        final saved = await repo.save(
          AssessmentWeightage(
            quizzes: 25,
            assignments: 15,
            terms: 60,
            updatedAt: DateTime.now(),
          ),
        );
        expect(saved.isRight(), isTrue);
        expect(
          saved.getOrElse((_) => throw StateError('Save failed.')).total,
          100,
        );
      },
    );
  });
}
