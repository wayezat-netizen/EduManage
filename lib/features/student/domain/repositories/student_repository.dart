/// Repository interface (domain) for student-facing reads. Everything a student
/// sees is read-only (build_plan §4A). Presentation depends on this abstraction.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/student_dashboard_summary.dart';

abstract class StudentRepository {
  /// KPIs for the signed-in student.
  Future<Either<Failure, StudentDashboardSummary>> dashboard();
}
