/// Repository interface (domain layer) for teacher-specific reads (the
/// dashboard summary). Presentation depends on this abstraction, never on
/// Supabase directly.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/teacher_dashboard_summary.dart';

abstract class TeacherRepository {
  /// KPIs + class list for the signed-in teacher.
Future<Either<Failure, TeacherDashboardSummary>> dashboard({String? staffId});
}
