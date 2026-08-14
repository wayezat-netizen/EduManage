library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/assessment_weightage.dart';

abstract class AssessmentWeightageRepository {
  Future<Either<Failure, AssessmentWeightage>> fetch();
  Future<Either<Failure, AssessmentWeightage>> save(AssessmentWeightage value);
}
