library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/class_performance_record.dart';

abstract class ClassPerformanceRepository {
  Future<Either<Failure, List<ClassPerformanceRecord>>> fetchMonthlyReport({
    required String sectionId,
    required DateTime month,
    String? termName,
  });
}
