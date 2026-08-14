library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../../../core/persistence/hive_boxes.dart';
import '../../../domain/entities/assessment_weightage.dart';
import '../../../domain/repositories/assessment_weightage_repository.dart';

class InMemoryAssessmentWeightageRepository
    implements AssessmentWeightageRepository {
  static const _key = 'assessment_weightage.v1';

  AssessmentWeightage _current() {
    final raw = AppMetaStore.getString(_key);
    if (raw == null) return AssessmentWeightage.defaults();
    final values = raw.split('|');
    if (values.length != 4) return AssessmentWeightage.defaults();
    final quizzes = double.tryParse(values[0]);
    final assignments = double.tryParse(values[1]);
    final terms = double.tryParse(values[2]);
    final updatedAt = DateTime.tryParse(values[3]);
    if (quizzes == null ||
        assignments == null ||
        terms == null ||
        updatedAt == null) {
      return AssessmentWeightage.defaults();
    }
    return AssessmentWeightage(
      quizzes: quizzes,
      assignments: assignments,
      terms: terms,
      updatedAt: updatedAt,
    );
  }

  @override
  Future<Either<Failure, AssessmentWeightage>> fetch() async =>
      Right(_current());

  @override
  Future<Either<Failure, AssessmentWeightage>> save(
    AssessmentWeightage value,
  ) async {
    if (value.quizzes < 0 || value.assignments < 0 || value.terms < 0) {
      return const Left(ValidationFailure('Weightages cannot be negative.'));
    }
    if (!value.isValid) {
      return const Left(
        ValidationFailure(
          'Quiz, assignment, and term weightages must total 100%.',
        ),
      );
    }
    final saved = value.copyWith(updatedAt: DateTime.now());
    await AppMetaStore.setString(
      _key,
      '${saved.quizzes}|${saved.assignments}|${saved.terms}|${saved.updatedAt.toIso8601String()}',
    );
    return Right(saved);
  }
}
