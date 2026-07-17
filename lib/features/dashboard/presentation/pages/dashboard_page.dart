/// Admin dashboard — school-wide KPIs (students, staff, fees, attendance), a
/// fee-collection trend chart, a compact fee-status donut chart, the most
/// recent admissions, an events calendar, and a cross-module activity feed.
/// Reads [AdminDashboardSummary] via the controller; renders loading / error
/// / data states (screen DoD).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../widgets/notification_bell.dart';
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
import '../widgets/admin_profile_menu.dart';
import '../../../school_setup/presentation/controllers/section_providers.dart';
import '../../../school_setup/presentation/controllers/class_providers.dart';
import '../../../subjects/data/subjects_repository.dart';

final _dashboardSubjectsProvider = FutureProvider<int>((ref) async =>
    (await SubjectsRepository().fetchSubjects()).length);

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
      data: (s) =>
          _AdminDashboardView(summary: s, adminName: user?.fullName ?? 'Admin'),
    );
  }
}

class _AdminDashboardView extends ConsumerWidget {
  const _AdminDashboardView({required this.summary, required this.adminName});

  final AdminDashboardSummary summary;
  final String adminName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final admissions = ref.watch(recentAdmissionsProvider);

    return DashboardShell(
      greeting: 'Good morning, $adminName',
      subtitle: "Here's what's happening across your campus today.",
      actions: [
        AppButton(
          label: 'Export',
          icon: Icons.download_rounded,
          variant: AppButtonVariant.ghost,
          onPressed: () =>
              AppSnackbar.info(context, 'Export is coming in a later phase.'),
        ),
        AppButton(
          label: 'New Admission',
          icon: Icons.add_rounded,
          onPressed: () => context.go('/admin/registration'),
        ),
        const SizedBox(width: 8),
        const NotificationBell(),
        const SizedBox(width: 4),
        // Avatar + dropdown: Edit Profile (opens a dialog) / Sign out.
        const AdminProfileMenu(),
      ],
      // Solid-color KPI cards matching the reference design — always exactly
      // 4, always one row (DashboardShell._kpiRow keeps them from wrapping).
      //
      // NOTE on trend fields (trendText / trendUp): AdminDashboardSummary
      // doesn't have real "vs last month" numbers yet, so these are
      // placeholders matching the reference screenshot's shape. Swap them for
      // real computed values once the backend/summary model exposes them.
      //
      // fallbackIcon: the reference design uses small illustrated icons
      // (graduation cap, staff, card, calendar). SolidStatCard renders these
      // as a big, low-opacity white watermark bleeding off the card's
      // top-right corner (see the class below) rather than a small emoji
      // badge — closer to the premium mockup look. Swap for a real PNG/SVG
      // via `watermarkAsset` later if you want bespoke illustrations instead
      // of Material icons.
      kpis: [
        SolidStatCard(
          label: 'Total Students',
          value: summary.totalStudents.toString(),
          fallbackIcon: Icons.school_rounded,
          color: const Color(0xFF2F6BFF),
          trendText: '3.2% vs last month',
          trendUp: true,
          footerLabel: 'See all students',
          onTap: () => context.go('/admin/students'),
        ),
        SolidStatCard(
          label: 'Total Staff',
          value: summary.totalStaff.toString(),
          fallbackIcon: Icons.groups_rounded,
          color: const Color(0xFF6D4EF0),
          trendText: '2 vs last month',
          trendUp: true,
          footerLabel: 'See all staff',
          // Routes to the combined Staff Dashboard (teaching + non-teaching,
          // i.e. teachers, librarians, etc.), not the filtered
          // StaffView.teaching-only list — see app_router.dart's
          // (AppRole.admin, 'staff-dashboard') route.
          onTap: () => context.go('/admin/staff-dashboard'),
        ),
        SolidStatCard(
          label: 'Fees Collected',
          value: _pkr(summary.feesCollected),
          fallbackIcon: Icons.credit_card_rounded,
          color: const Color(0xFF1DA96C),
          trendText: '11.0% vs last month',
          trendUp: true,
          footerLabel: 'View fee report',
          // '/admin/finance/fees' doesn't exist in app_router.dart — the
          // real route for a fee report view is 'reports-complete'
          // (CompleteFeeReportsPage), shared between finance and admin roles.
          onTap: () => context.go('/admin/reports-complete'),
        ),
        SolidStatCard(
          label: 'Attendance Today',
          value: '${(summary.attendanceTodayPct * 100).round()}%',
          fallbackIcon: Icons.calendar_today_rounded,
          color: const Color(0xFFEE9A2B),
          trendText: '1.4% vs yesterday',
          trendUp: false,
          footerLabel: 'View attendance',
          // '/admin/attendance' doesn't exist for the admin role in
          // app_router.dart (that bare path is the student view). The real
          // admin route for a report-style attendance view is
          // 'attendance-reports' (AttendanceReportsPage).
          onTap: () => context.go('/admin/attendance-reports'),
        ),
      ],
      primaryChart: _FeeCollectionCard(series: summary.feeCollectionSeries),
      secondaryChart: _FeeStatusCard(breakdown: summary.feeStatusBreakdown),
      // Dark hero strip — the mockup's "Transport — live monitoring".
      feature: Column(
        children: [
          _CampusDirectoryCard(
            students: summary.totalStudents,
            staff: summary.totalStaff,
          ),
          const SizedBox(height: 12),
          FeatureCard(
            title: 'Transport — live monitoring',
            subtitle:
                '7 routes active · 312 students on board · Route 7 running 15 min late.',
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
        ],
      ),
      tableCard: _RecentAdmissionsCard(admissions: admissions),
      // Right rail — compact calendar restored to match the prototype,
      // followed by today's schedule.
      rail: [
        const CalendarCard(),
        const SizedBox(height: 16),
        Builder(
          builder: (context) {
            final t = Theme.of(context).extension<AppTokens>()!;
            return ScheduleCard(
              title: "Today's Schedule",
              entries: [
                ScheduleEntry(
                  initials: 'SM',
                  title: 'Staff sync — Exams',
                  time: '09:00 – 10:00 AM',
                  color: t.green,
                ),
                ScheduleEntry(
                  initials: 'AK',
                  title: 'Fee committee review',
                  time: '11:30 – 12:30 PM',
                  color: t.violet,
                ),
                ScheduleEntry(
                  initials: 'PB',
                  title: 'Parent–Teacher meeting',
                  time: '02:00 – 04:00 PM',
                  color: t.amber,
                ),
                ScheduleEntry(
                  initials: 'RT',
                  title: 'Transport route audit',
                  time: '04:30 – 05:00 PM',
                  color: t.royal,
                ),
              ],
            );
          },
        ),
      ],
      banner: summary.feeStatusBreakdown.overdueCount > 0
          ? AlertBanner(
              title:
                  '${summary.feeStatusBreakdown.overdueCount} fee challans are overdue.',
              message:
                  'Send a batch reminder to guardians before the next late-fee cutoff.',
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

/// Quick links for the full school-management directory. Each card opens the
/// matching list or management page rather than acting as a display-only KPI.
class _CampusDirectoryCard extends ConsumerWidget {
  const _CampusDirectoryCard({required this.students, required this.staff});

  final int students;
  final int staff;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final sectionCount = ref.watch(sectionsProvider).valueOrNull?.length ?? 0;
    final classCount = ref.watch(classesProvider).valueOrNull?.length ?? 0;
    final subjectCount = ref.watch(_dashboardSubjectsProvider).valueOrNull ?? 0;
    const items = [
      (
        'Total Schools',
        '1',
        Icons.account_balance_rounded,
        '/admin/school-profile',
      ),
      ('Total Terms', '3', Icons.date_range_rounded, '/admin/terms'),
      ('Total Students', '', Icons.people_rounded, '/admin/students'),
      ('Total Staff', '', Icons.badge_rounded, '/admin/staff-dashboard'),
      ('Total Sections', '', Icons.category_rounded, '/admin/sections'),
      ('Total Classes', '', Icons.class_rounded, '/admin/classes'),
      (
        'Total Departments',
        '4',
        Icons.account_tree_rounded,
        '/admin/departments',
      ),
      ('Total Posts', '3', Icons.work_outline_rounded, '/admin/posts'),
      ('Total Subjects', '', Icons.menu_book_rounded, '/admin/subjects'),
      ('Total Exams', '0', Icons.assignment_rounded, '/admin/exam-assessments'),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Campus Directory',
            style: TextStyle(
              color: t.text,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Open any total to manage its records.',
            style: TextStyle(color: t.gray, fontSize: 12),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, c) {
              final columns = c.maxWidth >= 760
                  ? 5
                  : c.maxWidth >= 480
                  ? 3
                  : 2;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.7,
                children: [
                  for (final item in items)
                    _DirectoryTile(
                      label: item.$1,
                      count: item.$1 == 'Total Students'
                          ? '$students'
                          : item.$1 == 'Total Staff'
                          ? '$staff'
                          : item.$1 == 'Total Sections'
                          ? '$sectionCount'
                          : item.$1 == 'Total Classes'
                          ? '$classCount'
                          : item.$1 == 'Total Subjects'
                          ? '$subjectCount'
                          : item.$2,
                      icon: item.$3,
                      route: item.$4,
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DirectoryTile extends StatelessWidget {
  const _DirectoryTile({
    required this.label,
    required this.count,
    required this.icon,
    required this.route,
  });
  final String label, count, route;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Material(
      color: t.bg2,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.go(route),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(icon, color: t.royal, size: 22),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      count,
                      style: TextStyle(
                        color: t.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 19,
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: t.gray, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Premium solid-color KPI card: a diagonal gradient fill (derived from a
/// single [color]), a large low-opacity white watermark bleeding off the
/// top-right corner (an illustrated icon or asset, clipped to the card's
/// rounded corners), a big bold value + translucent label, a glassmorphic
/// trend pill, a thin divider, and a centered tappable footer link. Meant to
/// sit inside an Expanded so it fills whatever width DashboardShell gives it.
class SolidStatCard extends StatelessWidget {
  const SolidStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.trendText,
    required this.trendUp,
    required this.footerLabel,
    required this.color,
    required this.onTap,
    this.watermarkAsset,
    this.fallbackIcon,
  });

  final String label;
  final String value;

  /// e.g. "3.2% vs last month" — shown inside the trend pill.
  final String trendText;

  /// Controls the pill's arrow direction.
  final bool trendUp;

  /// Footer link text, e.g. "See all students".
  final String footerLabel;

  /// The card's primary/base color. The gradient, shadow, and translucent
  /// overlays are all derived from this single color.
  final Color color;

  final VoidCallback onTap;

  /// Optional path to a PNG/SVG asset used as the top-right watermark
  /// illustration. Takes priority over [fallbackIcon] when supplied.
  final String? watermarkAsset;

  /// Optional Flutter icon used as the watermark when no [watermarkAsset]
  /// is supplied. If both are null, no watermark is drawn.
  final IconData? fallbackIcon;

  static const double _radius = 16;

  /// Subtle diagonal gradient from a lighter tint of [color] to a slightly
  /// deeper one, so the card reads as "premium depth" rather than a single
  /// flat fill.
  List<Color> _gradientStops() {
    final lighter = Color.lerp(color, Colors.white, 0.12)!;
    final deeper = Color.lerp(color, Colors.black, 0.10)!;
    return [lighter, deeper];
  }

  Widget _buildWatermark() {
    if (watermarkAsset != null) {
      return Opacity(
        opacity: 0.14,
        child: ColorFiltered(
          // Force the asset to render as flat white so any PNG/SVG source
          // blends into the card the same way regardless of its original
          // colors.
          colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
          child: Image.asset(
            watermarkAsset!,
            width: 92,
            height: 92,
            fit: BoxFit.contain,
          ),
        ),
      );
    }
    if (fallbackIcon != null) {
      return Icon(
        fallbackIcon,
        size: 92,
color: Colors.white.withValues(alpha: 0.14), );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(_radius),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_radius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _gradientStops(),
          ),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.32),
              blurRadius: 16,
              offset: const Offset(0, 8),
              spreadRadius: -4,
            ),
          ],
        ),
        child: Stack(
          children: [
            // Watermark illustration — overflows the top-right corner
            // slightly; the outer ClipRRect keeps it inside the rounded
            // card shape.
            Positioned(top: -8, right: -8, child: _buildWatermark()),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(_radius),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        value,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        label,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.85),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Glassmorphic trend pill.
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              trendUp
                                  ? Icons.arrow_upward_rounded
                                  : Icons.arrow_downward_rounded,
                              color: Colors.white,
                              size: 11,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              trendText,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color: Colors.white.withOpacity(0.22),
                            ),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              footerLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 13,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fee-collection trend card. Chart area is now a fixed, compact height
/// (rather than expanding to fill the card) so it matches the smaller
/// reference layout instead of stretching to whatever height the grid gives
/// it.
class _FeeCollectionCard extends StatelessWidget {
  const _FeeCollectionCard({required this.series});

  final List<MonthlyFeePoint> series;

  static const double _chartHeight = 128;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fee Collection',
                      style: TextStyle(
                        color: t.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Monthly, current academic year',
                      style: TextStyle(color: t.gray, fontSize: 11),
                    ),
                  ],
                ),
              ),
              _LegendDot(color: t.royal, label: 'Collected'),
              const SizedBox(width: 12),
              _LegendDot(color: t.violet, label: 'Billed'),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: _chartHeight,
            child: AppAreaLineChart(
              primary: [
                for (final p in series) ChartPoint(p.label, p.collectedAmount),
              ],
              secondary: [
                for (final p in series) ChartPoint(p.label, p.billedAmount),
              ],
              valueFormatter: _pkr,
            ),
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
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: t.gray,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// Fee-status breakdown, shown as a compact donut chart (Paid / Pending /
/// Overdue) with a count-based legend beside it — matching the reference
/// design.
class _FeeStatusCard extends StatelessWidget {
  const _FeeStatusCard({required this.breakdown});

  final FeeStatusBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Fee Status',
            style: TextStyle(
              color: t.text,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Challans issued · this term',
            style: TextStyle(color: t.gray, fontSize: 11),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: _DonutChart(
                  values: [
                    breakdown.paidCount.toDouble(),
                    breakdown.pendingCount.toDouble(),
                    breakdown.overdueCount.toDouble(),
                  ],
                  colors: [t.royal, t.amber, t.red],
                  strokeWidth: 15,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _FeeStatusLegendRow(
                      color: t.royal,
                      label: 'Paid',
                      count: breakdown.paidCount,
                    ),
                    const SizedBox(height: 10),
                    _FeeStatusLegendRow(
                      color: t.amber,
                      label: 'Pending',
                      count: breakdown.pendingCount,
                    ),
                    const SizedBox(height: 10),
                    _FeeStatusLegendRow(
                      color: t.red,
                      label: 'Overdue',
                      count: breakdown.overdueCount,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeeStatusLegendRow extends StatelessWidget {
  const _FeeStatusLegendRow({
    required this.color,
    required this.label,
    required this.count,
  });

  final Color color;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: t.gray,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          _thousands(count),
          style: TextStyle(
            color: t.text,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// Simple ring/donut chart built with a CustomPainter — no chart package
/// dependency required. Draws one arc segment per value, starting at 12
/// o'clock, clockwise.
class _DonutChart extends StatelessWidget {
  const _DonutChart({
    required this.values,
    required this.colors,
    this.strokeWidth = 16,
    this.backgroundColor,
  });

  final List<double> values;
  final List<Color> colors;
  final double strokeWidth;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return CustomPaint(
      painter: _DonutChartPainter(
        values: values,
        colors: colors,
        strokeWidth: strokeWidth,
        backgroundColor: backgroundColor ?? t.border2,
      ),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  _DonutChartPainter({
    required this.values,
    required this.colors,
    required this.strokeWidth,
    required this.backgroundColor,
  });

  final List<double> values;
  final List<Color> colors;
  final double strokeWidth;
  final Color backgroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (a, b) => a + b);
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );

    // Track background (shows if total is 0, or as a subtle base ring).
    final trackPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawArc(rect, 0, 2 * math.pi, false, trackPaint);

    if (total <= 0) return;

    double startAngle = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      if (values[i] <= 0) continue;
      final sweep = (values[i] / total) * 2 * math.pi;
      final segmentPaint = Paint()
        ..color = colors[i % colors.length]
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      // Tiny gap between segments for separation.
      const gap = 0.02;
      canvas.drawArc(
        rect,
        startAngle + gap / 2,
        (sweep - gap).clamp(0, sweep),
        false,
        segmentPaint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.colors != colors ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}

/// Compact number formatting with thousands separators for legend counts
/// (e.g. `1,142`).
String _thousands(int value) {
  final whole = value.toString();
  final buf = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) buf.write(',');
    buf.write(whole[i]);
  }
  return buf.toString();
}

class _RecentAdmissionsCard extends StatelessWidget {
  const _RecentAdmissionsCard({required this.admissions});

  final AsyncValue<List<Registration>> admissions;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Recent Admissions',
          style: TextStyle(
            color: t.text,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Applications awaiting review',
          style: TextStyle(color: t.gray, fontSize: 12),
        ),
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
                          style: TextStyle(
                            color: t.text,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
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
              AppColumn(
                label: 'Status',
                cell: (r) => StatusBadge.forStatus(r.status),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Events calendar — right-rail card matching the prototype: month nav, a
// compact 7-column day grid with colored event dots, a type legend, and a
// tap-to-reveal info strip. Fully interactive: tapping ANY day (not just
// days with an event) selects it and updates the info strip, so the admin
// can page through the month and check any date, day by day.
//
// Events are inline mock data for now (Phase 1). When the backend swap
// happens, replace `_calendarEvents` with a provider that reads from a real
// `school_events` table, keeping this widget's shape unchanged.
// ---------------------------------------------------------------------------

enum _CalendarEventType { exam, sports, holiday, meeting }

class _CalendarEvent {
  const _CalendarEvent(this.title, this.type);
  final String title;
  final _CalendarEventType type;
}

const Map<String, _CalendarEvent> _calendarEvents = {
  '2026-07-20': _CalendarEvent('Mid-Term Exams Begin', _CalendarEventType.exam),
  '2026-07-28': _CalendarEvent('Sports Day Trials', _CalendarEventType.sports),
  '2026-08-14': _CalendarEvent(
    'Independence Day Holiday',
    _CalendarEventType.holiday,
  ),
  '2026-09-10': _CalendarEvent('Annual Sports Day', _CalendarEventType.sports),
  '2026-09-25': _CalendarEvent(
    'Parent-Teacher Meeting',
    _CalendarEventType.meeting,
  ),
  '2026-10-05': _CalendarEvent(
    'Final Term Exams Begin',
    _CalendarEventType.exam,
  ),
  '2026-12-20': _CalendarEvent(
    'Winter Break Begins',
    _CalendarEventType.holiday,
  ),
};

class CalendarCard extends StatefulWidget {
  const CalendarCard({super.key});

  @override
  State<CalendarCard> createState() => _CalendarCardState();
}

class _CalendarCardState extends State<CalendarCard> {
  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _dow = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  late DateTime _visibleMonth;
  late String _selectedKey;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
    _selectedKey = _keyForDate(now);
  }

  void _shift(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
  }

  String _keyFor(int day) =>
      _keyForDate(DateTime(_visibleMonth.year, _visibleMonth.month, day));

  String _keyForDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$dd';
  }

  Color _colorFor(_CalendarEventType type, AppTokens t) {
    switch (type) {
      case _CalendarEventType.exam:
        return t.red;
      case _CalendarEventType.sports:
        return t.amber;
      case _CalendarEventType.holiday:
        return t.green;
      case _CalendarEventType.meeting:
        return t.royal;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final now = DateTime.now();
    final firstOfMonth = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + 1,
      0,
    ).day;
    final leadingBlanks = firstOfMonth.weekday % 7;

    final cells = <Widget>[
      for (final label in _dow)
        Center(
          child: Text(
            label,
            style: TextStyle(
              color: t.gray,
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      for (var i = 0; i < leadingBlanks; i++) const SizedBox.shrink(),
      for (var day = 1; day <= daysInMonth; day++)
        Builder(
          builder: (_) {
            final key = _keyFor(day);
            final event = _calendarEvents[key];
            final isToday =
                now.year == _visibleMonth.year &&
                now.month == _visibleMonth.month &&
                now.day == day;
            final isSelected = key == _selectedKey;
            return _CalendarDayCell(
              day: day,
              isToday: isToday,
              isSelected: isSelected,
              dotColor: event != null ? _colorFor(event.type, t) : null,
              onTap: () => setState(() => _selectedKey = key),
            );
          },
        ),
    ];

    final selectedEvent = _calendarEvents[_selectedKey];
    final selectedDate = DateTime.tryParse(_selectedKey);
    final selectedLabel = selectedDate == null
        ? _selectedKey
        : '${selectedDate.day} ${_monthNames[selectedDate.month - 1].substring(0, 3)} ${selectedDate.year}';

    // Hard cap on width: whatever slot the parent layout hands this card
    // (a narrow side-rail in the 2-column breakpoint, or the full stacked
    // width in the 1-column breakpoint), the calendar itself never grows
    // past this size. This is what stops the day cells from ballooning
    // into giant squares when DashboardShell collapses to a single column.
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                  style: TextStyle(
                    color: t.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _CalNavButton(
                      icon: Icons.chevron_left_rounded,
                      onTap: () => _shift(-1),
                    ),
                    const SizedBox(width: 4),
                    _CalNavButton(
                      icon: Icons.chevron_right_rounded,
                      onTap: () => _shift(1),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Fixed cell size (not width-relative aspect ratio) — each day
            // cell is always ~34x26px regardless of how wide the parent slot
            // is, so there's no scenario where this grid can stretch out.
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisExtent: 26,
              ),
              itemCount: cells.length,
              itemBuilder: (_, i) => cells[i],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 3,
              children: [
                _CalLegendDot(color: t.red, label: 'Exam'),
                _CalLegendDot(color: t.amber, label: 'Sports'),
                _CalLegendDot(color: t.green, label: 'Holiday'),
                _CalLegendDot(color: t.royal, label: 'Meeting'),
              ],
            ),
            const SizedBox(height: 6),
            // Always-visible info strip for the selected day — updates as the
            // admin taps through different dates, whether or not that date has
            // an event.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: selectedEvent != null
                    ? t.royal.withOpacity(0.08)
                    : t.border2.withOpacity(0.4),
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                selectedEvent != null
                    ? '$selectedLabel — ${selectedEvent.title}'
                    : '$selectedLabel — No events',
                style: TextStyle(
                  color: selectedEvent != null ? t.royal : t.gray,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.day,
    required this.isToday,
    required this.isSelected,
    required this.dotColor,
    required this.onTap,
  });

  final int day;
  final bool isToday;
  final bool isSelected;
  final Color? dotColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final filled = isToday;
    final outlined = isSelected && !isToday;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: filled ? t.royal : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: outlined ? Border.all(color: t.royal, width: 1.2) : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              '$day',
              style: TextStyle(
                color: filled ? Colors.white : (outlined ? t.royal : t.text),
                fontSize: 10,
                fontWeight: (filled || outlined || dotColor != null)
                    ? FontWeight.w700
                    : FontWeight.w400,
              ),
            ),
            if (dotColor != null)
              Positioned(
                bottom: 1,
                child: Container(
                  width: 3.5,
                  height: 3.5,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Small nav button with a light tinted background, matching the reference
/// screenshot's soft blue chevron buttons.
class _CalNavButton extends StatelessWidget {
  const _CalNavButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 20,
        height: 20,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: t.royal.withOpacity(0.10),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, size: 12, color: t.royal),
      ),
    );
  }
}

class _CalLegendDot extends StatelessWidget {
  const _CalLegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 5.5,
          height: 5.5,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 3.5),
        Text(label, style: TextStyle(color: t.gray, fontSize: 9)),
      ],
    );
  }
}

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
