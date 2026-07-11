/// Phase-1 in-memory [StudentRepository] — canned dashboard data, no backend.
/// Swapped for a Supabase-backed impl in Phase 2.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../domain/entities/student_dashboard_summary.dart';
import '../../../domain/repositories/student_repository.dart';

class InMemoryStudentRepository implements StudentRepository {
  @override
  Future<Either<Failure, StudentDashboardSummary>> dashboard() async {
    return const Right(
      StudentDashboardSummary(
        attendancePct: 0.94,
        // feesDue is DERIVED from the shared finance challans in
        // StudentDashboardController (kept in sync with the Fee Status page);
        // this placeholder is overridden there.
        feesDue: 0,
        unreadNotices: 4,
        classesToday: 5,
        nextClass: 'Mathematics · 08:00',
      ),
    );
  }
}
