/// Repository interface (domain layer) for admin-dashboard reads. Presentation
/// depends on this abstraction, never on Supabase directly.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/admin_dashboard_summary.dart';

abstract class DashboardRepository {
  /// School-wide KPIs + at-a-glance panels for the admin dashboard.
  Future<Either<Failure, AdminDashboardSummary>> adminDashboard();
}
