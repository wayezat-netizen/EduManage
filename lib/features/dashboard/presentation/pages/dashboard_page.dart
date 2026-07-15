/// Admin dashboard — school-wide KPIs (students, staff, fees, attendance), a
/// fee-collection trend chart, a fee-status donut, the most recent admissions,
/// and a cross-module activity feed. Reads [AdminDashboardSummary] via the
/// controller; renders loading / error / data states (screen DoD).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../students/domain/entities/registration.dart';
import '../../domain/entities/admin_dashboard_summary.dart';
import '../../domain/entities/fee_status_breakdown.dart';
import '../../domain/entities/monthly_fee_point.dart';
import '../controllers/admin_dashboard_controller.dart';
import '../controllers/dashboard_providers.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final summary = ref.watch(adminDashboardControllerProvider);

    return summary.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Padding(
        padding: const EdgeInsets.all(24),
        child: EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load the dashboard',
          message: error is Failure ? error.message : error.toString(),
          action: FilledButton(
            onPressed: () => ref.invalidate(adminDashboardControllerProvider),
            child: const Text('Retry'),
          ),
        ),
      ),
      data: (s) => _AdminDashboardView(summary: s, adminName: user?.fullName ?? 'Admin'),
    );
  }
}

class _AdminDashboardView extends ConsumerWidget {
  const _AdminDashboardView({required this.summary, required this.adminName});

  final AdminDashboardSummary summary;
  final String adminName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final admissions = ref.watch(recentAdmissionsProvider);

    return DashboardShell(
      greeting: 'Good morning, $adminName',
      subtitle: "Here's what's happening across your campus today.",
      actions: [
        AppButton(
          label: 'Export',
          icon: Icons.download_rounded,
          variant: AppButtonVariant.ghost,
          onPressed: () => AppSnackbar.info(context, 'Export is coming in a later phase.'),
        ),
        AppButton(
          label: 'New Admission',
          icon: Icons.add_rounded,
          onPressed: () => context.go('/admin/registration'),
        ),
      ],
      // Bold, vivid gradient KPI cards (mirrors design_bold_dashboard.html).
      // Blue leads; violet + amber add energy; the money card is deliberately
      // green — the one place green stays a primary accent.
      kpis: [
        GradientStatCard(
          label: 'Total Students',
          value: summary.totalStudents.toString(),
          icon: Icons.people_rounded,
          gradient: t.gradientBlue,
          delta: _pctDelta(summary.studentsDeltaPct),
          deltaPositive: (summary.studentsDeltaPct ?? 0) >= 0,
          sparkline: const [.30, .42, .36, .55, .5, .68, .62, .85],
        ),
        GradientStatCard(
          label: 'Total Staff',
          value: summary.totalStaff.toString(),
          icon: Icons.badge_rounded,
          gradient: t.gradientViolet,
          delta: _signedInt(summary.staffDelta),
          deltaPositive: (summary.staffDelta ?? 0) >= 0,
          sparkline: const [.4, .36, .5, .46, .58, .5, .66, .64],
        ),
        GradientStatCard(
          label: 'Fees Collected',
          value: _pkr(summary.feesCollected),
          icon: Icons.payments_rounded,
          gradient: t.gradientGreen,
          delta: _pctDelta(summary.feesDeltaPct),
          deltaPositive: (summary.feesDeltaPct ?? 0) >= 0,
          sparkline: const [.24, .4, .36, .6, .54, .74, .68, .92],
        ),
        GradientStatCard(
          label: 'Attendance Today',
          value: '${(summary.attendanceTodayPct * 100).round()}%',
          icon: Icons.event_available_rounded,
          gradient: t.gradientAmber,
          delta: _pctDelta(summary.attendanceDeltaPct),
          deltaPositive: (summary.attendanceDeltaPct ?? 0) >= 0,
          sparkline: const [.6, .66, .56, .72, .62, .74, .68, .78],
        ),
      ],
      primaryChart: _FeeCollectionCard(series: summary.feeCollectionSeries),
      secondaryChart: _FeeStatusCard(breakdown: summary.feeStatusBreakdown),
      // Dark hero strip — the mockup's "Transport — live monitoring".
      feature: FeatureCard(
        title: 'Transport — live monitoring',
        subtitle: '7 routes active · 312 students on board · Route 7 running 15 min late.',
        leadingIcon: Icons.directions_bus_rounded,
        actions: [
          FeatureAction(
            icon: Icons.place_rounded,
            label: 'Live buses',
            onTap: () => context.go('/admin/transport'),
          ),
          FeatureAction(
            icon: Icons.event_seat_rounded,
            label: 'Bookings',
            onTap: () => context.go('/admin/transport'),
          ),
        ],
      ),
      tableCard: _RecentAdmissionsCard(admissions: admissions),
      // Right rail — calendar + today's schedule (mockup layout).
      rail: [
        const MiniCalendarCard(
          markers: {4: Color(0xFF6D4EF0), 12: Color(0xFFEE9A2B), 14: Color(0xFFEF5340), 19: Color(0xFF6D4EF0), 27: Color(0xFFEE9A2B)},
        ),
        ScheduleCard(
          title: "Today's Schedule",
          entries: [
            ScheduleEntry(initials: 'SM', title: 'Staff sync — Exams', time: '09:00 – 10:00 AM', color: t.green),
            ScheduleEntry(initials: 'AK', title: 'Fee committee review', time: '11:30 – 12:30 PM', color: t.violet),
            ScheduleEntry(initials: 'PB', title: 'Parent–Teacher meeting', time: '02:00 – 04:00 PM', color: t.amber),
            ScheduleEntry(initials: 'RT', title: 'Transport route audit', time: '04:30 – 05:00 PM', color: t.royal),
          ],
        ),
      ],
      banner: summary.feeStatusBreakdown.overdueCount > 0
          ? AlertBanner(
              title: '${summary.feeStatusBreakdown.overdueCount} fee challans are overdue.',
              message: 'Send a batch reminder to guardians before the next late-fee cutoff.',
              ctaLabel: 'Send reminders',
              onCta: () => AppSnackbar.info(
                context,
                'Reminders will be sent via a background job — Phase 2.',
              ),
              dismissKey: 'admin-dashboard-overdue-banner',
            )
          : null,
    );
  }
}

class _FeeCollectionCard extends StatelessWidget {
  const _FeeCollectionCard({required this.series});

  final List<MonthlyFeePoint> series;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fee Collection',
                      style: TextStyle(color: t.text, fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Monthly, current academic year',
                      style: TextStyle(color: t.gray, fontSize: 12),
                    ),
                  ],
                ),
              ),
              _LegendDot(color: t.royal, label: 'Collected'),
              const SizedBox(width: 14),
              _LegendDot(color: t.border2, label: 'Billed'),
            ],
          ),
          const SizedBox(height: 18),
          AppAreaLineChart(
            primary: [for (final p in series) ChartPoint(p.label, p.collectedAmount)],
            secondary: [for (final p in series) ChartPoint(p.label, p.billedAmount)],
            valueFormatter: _pkr,
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: t.gray, fontSize: 11.5, fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class _FeeStatusCard extends StatelessWidget {
  const _FeeStatusCard({required this.breakdown});

  final FeeStatusBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Fee Status', style: TextStyle(color: t.text, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('Challans issued · this term', style: TextStyle(color: t.gray, fontSize: 12)),
          const SizedBox(height: 18),
          AppDonutChart(
            // Paid = brand blue (blue-led direction); pending/overdue keep
            // their semantic amber/red so status stays readable.
            segments: [
              DonutSegment('Paid', breakdown.paidCount.toDouble(), t.royal),
              DonutSegment('Pending', breakdown.pendingCount.toDouble(), t.amber),
              DonutSegment('Overdue', breakdown.overdueCount.toDouble(), t.red),
            ],
            centerValue: '${(breakdown.paidPct * 100).round()}%',
            centerCaption: 'collected',
          ),
        ],
      ),
    );
  }
}

class _RecentAdmissionsCard extends StatelessWidget {
  const _RecentAdmissionsCard({required this.admissions});

  final AsyncValue<List<Registration>> admissions;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Admissions',
          style: TextStyle(color: t.text, fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text('Applications awaiting review', style: TextStyle(color: t.gray, fontSize: 12)),
        const SizedBox(height: 12),
        AsyncView<List<Registration>>(
          value: admissions,
          refresh: recentAdmissionsProvider,
          emptyTitle: 'No recent admissions',
          builder: (list) => AppDataTable<Registration>(
            rows: list,
            columns: [
              AppColumn(
                label: 'Applicant',
                cell: (r) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Avatar.forName('${r.firstName} ${r.lastName}', size: 32),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${r.firstName} ${r.lastName}',
                          style: TextStyle(color: t.text, fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        Text(
                          r.className ?? '—',
                          style: TextStyle(color: t.gray, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              AppColumn(label: 'Class', cell: (r) => Text(r.className ?? '—')),
              AppColumn(
                label: 'Fee',
                numeric: true,
                cell: (r) {
                  final fee = feeForClassName(r.className);
                  return Text(fee == null ? '—' : _pkr(fee));
                },
              ),
              AppColumn(label: 'Status', cell: (r) => StatusBadge.forStatus(r.status)),
            ],
          ),
        ),
      ],
    );
  }
}

String? _pctDelta(double? v) => v == null ? null : '${v >= 0 ? '+' : ''}${v.toStringAsFixed(1)}%';

String? _signedInt(int? v) => v == null ? null : '${v >= 0 ? '+' : ''}$v';

/// Compact PKR formatting with thousands separators (e.g. `Rs 27,000`).
String _pkr(double amount) {
  final whole = amount.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) buf.write(',');
    buf.write(whole[i]);
  }
  return 'Rs $buf';
}
