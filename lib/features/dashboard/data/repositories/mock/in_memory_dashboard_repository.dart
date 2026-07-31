/// Phase-1 in-memory [DashboardRepository] — derives the admin KPIs from the
/// same seed data the other modules use (attendance classes, staff roster,
/// fee challans) so every screen tells a consistent story. Swapped for a
/// Supabase-backed aggregate (or a materialized view) in Phase 2.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/error/failure.dart';
import '../../../../attendance/data/repositories/mock/mock_attendance_data.dart';
import '../../../../finance/data/repositories/mock/mock_finance_data.dart';
import '../../../../teachers/data/repositories/mock/mock_staff_data.dart';
import '../../../domain/entities/admin_dashboard_summary.dart';
import '../../../domain/entities/fee_status_breakdown.dart';
import '../../../domain/entities/monthly_fee_point.dart';
import '../../../domain/entities/schedule_item.dart';
import '../../../domain/repositories/dashboard_repository.dart';
import 'mock_activity_data.dart';

class InMemoryDashboardRepository implements DashboardRepository {
  @override
  Future<Either<Failure, AdminDashboardSummary>> adminDashboard() async {
    // Students / classes — reuse the attendance seed.
    final totalStudents = seedClasses.fold<int>(
      0,
      (sum, c) => sum + c.studentCount,
    );

    // Staff roster — reuse the teachers seed.
    final staff = seedStaff();

    // Fees — reuse the finance seed.
    final challans = seedChallans();
    final collected = challans
        .where((c) => c.status == FeeStatus.paid)
        .fold<double>(0, (sum, c) => sum + c.amount);
    final billed = challans.fold<double>(0, (sum, c) => sum + c.amount);

    final feeStatusBreakdown = FeeStatusBreakdown(
      paidCount: challans.where((c) => c.status == FeeStatus.paid).length,
      pendingCount: challans.where((c) => c.status == FeeStatus.pending).length,
      overdueCount: challans
          .where((c) => c.status == FeeStatus.overdue || c.isOverdue)
          .length,
    );

    return Right(
      AdminDashboardSummary(
        totalStudents: totalStudents,
        totalStaff: staff.length,
        attendanceTodayPct: 0.946,
        feesCollected: collected,
        feeCollectionSeries: _feeSeries(collected, billed),
        feeStatusBreakdown: feeStatusBreakdown,
        recentActivity: seedActivity(),
        todaysSchedule: _todaysSchedule(),
        studentsDeltaPct: 3.2,
        staffDelta: 2,
        feesDeltaPct: 11.0,
        attendanceDeltaPct: -1.4,
      ),
    );
  }

  /// Synthesizes a 6-month ramp ending at today's actual collected/billed
  /// totals, so the trend chart has something realistic to show without
  /// needing a real per-month ledger yet (Phase-1 mock).
  List<MonthlyFeePoint> _feeSeries(double collectedNow, double billedNow) {
    const months = ['Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul'];
    const growth = [0.58, 0.66, 0.74, 0.83, 0.91, 1.0];
    return [
      for (var i = 0; i < months.length; i++)
        MonthlyFeePoint(
          label: months[i],
          collectedAmount: collectedNow * growth[i],
          billedAmount: billedNow * growth[i],
        ),
    ];
  }

  /// Static mock rows for the "Today's Schedule" rail card (Phase-1). Swap
  /// for a real `school_events`/`timetable` query in Phase 2.
  List<ScheduleItem> _todaysSchedule() => const [
        ScheduleItem(
          initials: 'AS',
          title: 'Morning Assembly',
          time: '8:00 AM',
          category: ScheduleCategory.assembly,
        ),
        ScheduleItem(
          initials: 'ST',
          title: 'Staff Meeting',
          time: '10:30 AM',
          category: ScheduleCategory.staff,
        ),
        ScheduleItem(
          initials: 'AD',
          title: 'New Admissions Review',
          time: '12:00 PM',
          category: ScheduleCategory.admissions,
        ),
        ScheduleItem(
          initials: 'PT',
          title: 'Parent-Teacher Meeting',
          time: '2:00 PM',
          category: ScheduleCategory.meeting,
        ),
        ScheduleItem(
          initials: 'TR',
          title: 'Transport Route Check',
          time: '3:30 PM',
          category: ScheduleCategory.transport,
        ),
      ];
}