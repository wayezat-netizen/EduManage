/// Phase-1 in-memory [DashboardRepository] — derives the admin KPIs from the
/// same seed data the other modules use (attendance classes, staff roster,
/// fee challans, notices) so every screen tells a consistent story. Swapped for
/// a Supabase-backed aggregate (or a materialized view) in Phase 2.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/error/failure.dart';
import '../../../../attendance/data/repositories/mock/mock_attendance_data.dart';
import '../../../../finance/data/repositories/mock/mock_finance_data.dart';
import '../../../../notices/data/repositories/mock/in_memory_notice_repository.dart';
import '../../../../students/data/repositories/mock/mock_registration_repository.dart';
import '../../../../students/domain/entities/registration.dart';
import '../../../../teachers/data/repositories/mock/mock_staff_data.dart';
import '../../../domain/entities/admin_dashboard_summary.dart';
import '../../../domain/repositories/dashboard_repository.dart';

class InMemoryDashboardRepository implements DashboardRepository {
  @override
  Future<Either<Failure, AdminDashboardSummary>> adminDashboard() async {
    // Students / classes — reuse the attendance seed.
    final totalStudents =
        seedClasses.fold<int>(0, (sum, c) => sum + c.studentCount);

    // Staff roster — reuse the teachers seed.
    final staff = seedStaff();
    final totalTeachers =
        staff.where((s) => s.post.toLowerCase() == 'teacher').length;

    // Fees — reuse the finance seed.
    final challans = seedChallans();
    final collected = challans
        .where((c) => c.status == FeeStatus.paid)
        .fold<double>(0, (sum, c) => sum + c.amount);
    final outstanding = challans
        .where((c) => c.status != FeeStatus.paid)
        .fold<double>(0, (sum, c) => sum + c.amount);
    final overdue = challans
        .where((c) => c.status == FeeStatus.overdue || c.isOverdue)
        .length;

    // Notices — reuse the notices seed for the recent-notices panel.
    final noticesResult = await InMemoryNoticeRepository().fetchNotices();
    final notices = noticesResult.getOrElse((_) => const []);

    // Pending admissions — derive from the real admission pipeline so the KPI
    // matches the Admission queue.
    final registrations = await MockRegistrationRepository().fetchRegistrations();
    final pendingAdmissions = registrations
        .where((r) => r.status == RegistrationStatus.pending)
        .length;

    return Right(
      AdminDashboardSummary(
        totalStudents: totalStudents,
        totalStaff: staff.length,
        totalTeachers: totalTeachers,
        attendanceTodayPct: 0.94,
        feesCollected: collected,
        feesOutstanding: outstanding,
        overdueChallans: overdue,
        pendingAdmissions: pendingAdmissions,
        activeNotices: notices.length,
        recentNotices: notices.take(4).toList(),
      ),
    );
  }
}
