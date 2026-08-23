/// The admin dashboard's KPIs, aggregated from the repositories the rest of
/// the app already writes through — the roster, the staff list, the challan
/// ledger and the attendance register.
///
/// It replaces a Phase-1 aggregate that read the offline seed files directly
/// (`seedClasses` / `seedStaff()` / `seedChallans()`) and padded the rest with
/// invented figures: a fixed 94.6% attendance, a synthesized six-month fee ramp
/// and a canned activity feed. Those numbers looked live and were not, so the
/// dashboard disagreed with every screen it links to.
///
/// No new data source: every figure here comes from an existing repository, so
/// what an admin sees on the dashboard is what they see inside the module.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../attendance/presentation/controllers/attendance_providers.dart';
import '../../../finance/domain/entities/fee_challan.dart';
import '../../../finance/presentation/controllers/finance_providers.dart';
import '../../../students/data/repositories/mock/mock_student_data.dart'
    show StudentStatus;
import '../../../students/presentation/controllers/student_providers.dart';
import '../../../teachers/presentation/controllers/staff_providers.dart';
import '../../domain/entities/admin_dashboard_summary.dart';
import '../../domain/entities/fee_status_breakdown.dart';
import '../../domain/entities/monthly_fee_point.dart';
import '../../domain/repositories/dashboard_repository.dart';

/// How many months the fee-collection trend covers.
const _seriesMonths = 6;

const _monthLabels = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

class LiveDashboardRepository implements DashboardRepository {
  LiveDashboardRepository(this._ref);

  final Ref _ref;

  @override
  Future<Either<Failure, AdminDashboardSummary>> adminDashboard() async {
    try {
      final students = await _ref.read(studentsProvider.future);
      final totalStudents = students
          .where((s) => s.status == StudentStatus.active)
          .length;

      final staffResult = await _ref.read(staffRepositoryProvider).fetchStaff();
      final totalStaff = staffResult
          .getOrElse((_) => const [])
          .where((s) => s.status == StaffStatus.active)
          .length;

      final challans =
          (await _ref.read(challanRepositoryProvider).fetchChallans())
              .getOrElse((_) => const []);

      final series = _feeSeries(challans);
      final thisMonth = series.isEmpty ? null : series.last;
      final lastMonth = series.length < 2 ? null : series[series.length - 2];

      final attendance = await _attendanceToday();

      return Right(
        AdminDashboardSummary(
          totalStudents: totalStudents,
          totalStaff: totalStaff,
          attendanceTodayPct: attendance.todayPct,
          feesCollected: thisMonth?.collectedAmount ?? 0,
          feeCollectionSeries: series,
          feeStatusBreakdown: _breakdown(challans),
          // Both panels were dropped from the page in the redesign (the right
          // rail is the calendar + the performance lookup). Serving empty lists
          // is honest; the old seeds were fiction.
          recentActivity: const [],
          todaysSchedule: const [],
          // Deltas are reported only where a real comparison exists. The roster
          // and the staff list carry no month-over-month history, so their tiles
          // show no badge rather than an invented one.
          studentsDeltaPct: null,
          staffDelta: null,
          feesDeltaPct: pctChange(
            lastMonth?.collectedAmount,
            thisMonth?.collectedAmount,
          ),
          attendanceDeltaPct: attendance.deltaPct,
        ),
      );
    } on Failure catch (failure) {
      return Left(failure);
    } catch (error) {
      return Left(UnknownFailure('Could not load the dashboard: $error'));
    }
  }

  FeeStatusBreakdown _breakdown(List<FeeChallan> challans) =>
      FeeStatusBreakdown(
        paidCount: challans.where((c) => c.isSettled).length,
        pendingCount: challans
            .where(
              (c) =>
                  !c.isSettled &&
                  !c.isOverdue &&
                  c.status != FeeStatus.overdue,
            )
            .length,
        overdueCount: challans
            .where(
              (c) =>
                  !c.isSettled &&
                  (c.isOverdue || c.status == FeeStatus.overdue),
            )
            .length,
      );

  /// Billed vs collected for each of the last [_seriesMonths] calendar months.
  ///
  /// A challan is billed in its billing month (`billingPeriod`, falling back to
  /// the issue date) and collected in the month the money arrived (`paidDate`,
  /// falling back to the issue date for rows that predate payment records).
  List<MonthlyFeePoint> _feeSeries(List<FeeChallan> challans) {
    final now = DateTime.now();
    final months = [
      for (var i = _seriesMonths - 1; i >= 0; i--)
        DateTime(now.year, now.month - i),
    ];

    String key(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}';

    final billed = <String, double>{};
    final collected = <String, double>{};
    for (final c in challans) {
      final billMonth = c.billingPeriod ?? key(c.issueDate);
      billed[billMonth] = (billed[billMonth] ?? 0) + c.payable;
      if (c.received > 0) {
        final paidMonth = key(c.paidDate ?? c.issueDate);
        collected[paidMonth] = (collected[paidMonth] ?? 0) + c.received;
      }
    }

    return [
      for (final m in months)
        MonthlyFeePoint(
          label: _monthLabels[m.month - 1],
          collectedAmount: collected[key(m)] ?? 0,
          billedAmount: billed[key(m)] ?? 0,
        ),
    ];
  }

  /// Today's attendance across every class the signed-in admin can see, and how
  /// it compares with the most recent day that was actually marked.
  ///
  /// `teacherClasses()` is the same call the Mark Attendance picker makes, so
  /// the dashboard counts exactly the sections this role is allowed to open —
  /// never a hardcoded class list.
  Future<({double todayPct, double? deltaPct})> _attendanceToday() async {
    final repo = _ref.read(attendanceRepositoryProvider);
    final classes = (await repo.teacherClasses()).getOrElse((_) => const []);
    if (classes.isEmpty) return (todayPct: 0.0, deltaPct: null);

    Future<double?> pctFor(DateTime day) async {
      var present = 0;
      var marked = 0;
      for (final c in classes) {
        final roster = (await repo.rosterForClass(classId: c.id, date: day))
            .getOrElse((_) => const []);
        for (final r in roster) {
          if (r.status.isEmpty) continue;
          marked++;
          if (r.status == AttendanceStatus.present ||
              r.status == AttendanceStatus.late) {
            present++;
          }
        }
      }
      if (marked == 0) return null;
      return present / marked;
    }

    final today = dateOnly(DateTime.now());
    final todayPct = await pctFor(today);

    // Compare against the most recent earlier school day that has marks —
    // "yesterday" is meaningless on a Monday or the day after a holiday.
    //
    // Capped at three school days back: every attempt costs one read per class,
    // so an unbounded search would make a school with forty sections pay
    // hundreds of round trips to draw one badge. Three days covers a weekend
    // and a single holiday; beyond that the tile simply shows no badge.
    double? previousPct;
    for (var back = 1, tried = 0; back <= 7 && tried < 3; back++) {
      final day = today.subtract(Duration(days: back));
      if (day.weekday == DateTime.saturday || day.weekday == DateTime.sunday) {
        continue;
      }
      tried++;
      previousPct = await pctFor(day);
      if (previousPct != null) break;
    }

    return (
      todayPct: todayPct ?? 0,
      deltaPct: todayPct == null
          ? null
          : pctChange(
              previousPct == null ? null : previousPct * 100,
              todayPct * 100,
            ),
    );
  }
}

/// Percentage change from [before] to [after]; null when there is no
/// meaningful baseline to compare against.
double? pctChange(double? before, double? after) {
  if (before == null || after == null || before <= 0) return null;
  return (after - before) / before * 100;
}
