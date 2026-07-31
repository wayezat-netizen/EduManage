/// Admin dashboard — school-wide KPIs (students, staff, fees, attendance), a
/// fee-collection trend chart, a compact fee-status donut chart, an events
/// calendar, today's schedule, and a cross-module activity feed.
/// Reads [AdminDashboardSummary] via the controller; renders loading / error
/// / data states (screen DoD).
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';

import '../widgets/notification_bell.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/money_format.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/admin_dashboard_summary.dart';
import '../../domain/entities/fee_status_breakdown.dart';
import '../../domain/entities/monthly_fee_point.dart';
import '../controllers/admin_dashboard_controller.dart';
import '../widgets/admin_profile_menu.dart';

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
    final t = Theme.of(context).extension<AppTokens>()!;

    // Decorative sparkline for the Fees card, derived from the real monthly
    // collection series (normalized 0..1). The other cards use small static
    // trends since the summary model doesn't expose their history yet.
    final feeSpark = _normalize([
      for (final p in summary.feeCollectionSeries) p.collectedAmount,
    ]);

    return DashboardShell(
      greeting: 'Good morning, $adminName',
      subtitle: "Here's what's happening across your campus today.",
      search: const _DashboardSearchField(),
      actions: [
        AppButton(
          label: 'New Admission',
          icon: Icons.add_rounded,
          onPressed: () => context.go('/admin/registration'),
        ),
        const SizedBox(width: 4),
        const NotificationBell(),
        const SizedBox(width: 2),
        // Avatar + dropdown: Edit Profile (opens a dialog) / Sign out.
        const AdminProfileMenu(),
      ],
      // Four calm, light KPI tiles (shared [StatCard]) — icon badge, big
      // number, growth pill, caption and a sparkline. Always exactly 4, always
      // one row (DashboardShell._kpiRow keeps them from wrapping).
      //
      // NOTE on delta fields: AdminDashboardSummary doesn't expose real "vs
      // last month" numbers yet, so these are placeholders matching the
      // reference's shape. Swap them for computed values once the summary model
      // carries history. The Fees card's sparkline IS real (derived from the
      // monthly collection series); the others are static decorative trends.
      // The KPI row is the hero of this page, so these use the bold gradient
      // surface. Tints stay inside the brand's cool family — royal, indigo,
      // teal and sky — so four distinct tiles still read as one system.
      kpis: [
        StatCard(
          bold: true,
          tint: t.royal,
          label: 'Total Students',
          value: _thousands(summary.totalStudents),
          icon: Icons.school_rounded,
          delta: '3.2%',
          caption: 'vs last month',
          sparkline: const [0.2, 0.35, 0.28, 0.5, 0.44, 0.66, 0.6, 0.82],
          onTap: () => context.go('/admin/students'),
        ),
        StatCard(
          bold: true,
          tint: const Color(0xFF4F46E5),
          label: 'Teaching & Staff',
          value: _thousands(summary.totalStaff),
          icon: Icons.groups_rounded,
          delta: '2',
          caption: 'vs last month',
          sparkline: const [0.4, 0.32, 0.5, 0.42, 0.62, 0.5, 0.72, 0.66],
          // Routes to the combined Staff Dashboard (teaching + non-teaching),
          // not the filtered StaffView.teaching-only list — see app_router.dart's
          // (AppRole.admin, 'staff-dashboard') route.
          onTap: () => context.go('/admin/staff-dashboard'),
        ),
        StatCard(
          bold: true,
          tint: const Color(0xFF0E7490),
          label: 'Fees Collected (July)',
          value: formatPkr(summary.feesCollected),
          icon: Icons.payments_rounded,
          delta: '11%',
          caption: 'vs last month',
          sparkline: feeSpark,
          // '/admin/finance/fees' doesn't exist — the real fee-report route is
          // 'reports-complete' (CompleteFeeReportsPage), shared with finance.
          onTap: () => context.go('/admin/reports-complete'),
        ),
        StatCard(
          bold: true,
          tint: const Color(0xFF0284C7),
          label: 'Attendance Today',
          value: '${(summary.attendanceTodayPct * 100).round()}%',
          icon: Icons.fact_check_rounded,
          delta: '1.4%',
          deltaPositive: false,
          caption: 'vs yesterday',
          sparkline: const [0.6, 0.5, 0.7, 0.44, 0.62, 0.4, 0.58, 0.46],
          // '/admin/attendance' is the student view; the admin report-style
          // route is 'attendance-reports' (AttendanceReportsPage).
          onTap: () => context.go('/admin/attendance-reports'),
        ),
      ],
      primaryChart: _FeeCollectionCard(
        feeCollectionSeries: summary.feeCollectionSeries,
      ),
      secondaryChart: _FeeStatusCard(breakdown: summary.feeStatusBreakdown),
      tableCard: null,
      // Right rail: compact calendar on top, then today's schedule at the
      // bottom absorbing the remaining height. The schedule now carries a full
      // day's agenda — with Recent Admissions gone it is the rail's flexible
      // member over a much taller band, and three rows spread across that much
      // space read as a half-empty card rather than a schedule.
      rail: [
        const CalendarCard(),
        ScheduleCard(
          title: "Today's Schedule",
          onViewAll: () => context.go('/admin/timetable'),
          entries: [
            ScheduleEntry(
              initials: 'AS',
              title: 'Morning assembly',
              time: '07:45 – 08:15 AM',
              color: t.royal,
              trailingIcon: Icons.campaign_rounded,
            ),
            ScheduleEntry(
              initials: 'SM',
              title: 'Staff sync — Exams',
              time: '09:00 – 10:00 AM',
              color: t.green,
              trailingIcon: Icons.event_note_rounded,
            ),
            ScheduleEntry(
              initials: 'AV',
              title: 'Admissions panel — Grade 6',
              time: '10:15 – 11:15 AM',
              color: t.royalLight,
              trailingIcon: Icons.how_to_reg_rounded,
            ),
            ScheduleEntry(
              initials: 'AK',
              title: 'Fee committee review',
              time: '11:30 – 12:30 PM',
              color: t.violet,
              trailingIcon: Icons.groups_rounded,
            ),
            ScheduleEntry(
              initials: 'LB',
              title: 'Lab safety inspection',
              time: '01:00 – 01:45 PM',
              color: t.gold,
              trailingIcon: Icons.science_rounded,
            ),
            ScheduleEntry(
              initials: 'PB',
              title: 'Parent–Teacher meeting',
              time: '02:00 – 04:00 PM',
              color: t.amber,
              trailingIcon: Icons.timer_outlined,
            ),
            ScheduleEntry(
              initials: 'TR',
              title: 'Transport dispatch check',
              time: '04:15 – 05:00 PM',
              color: t.red,
              trailingIcon: Icons.directions_bus_rounded,
            ),
          ],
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

/// Header search box. Submitting jumps to the Students directory (the widest
/// searchable list) with the query — a real destination rather than a
/// decorative field.
class _DashboardSearchField extends StatefulWidget {
  const _DashboardSearchField();

  @override
  State<_DashboardSearchField> createState() => _DashboardSearchFieldState();
}

class _DashboardSearchFieldState extends State<_DashboardSearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(String value) {
    final q = value.trim();
    if (q.isEmpty) return;
    context.go('/admin/students?q=${Uri.encodeQueryComponent(q)}');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return SizedBox(
      height: 42,
      child: TextField(
        controller: _controller,
        onSubmitted: _submit,
        textInputAction: TextInputAction.search,
        style: TextStyle(color: t.text, fontSize: 13.5),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: t.surface,
          hintText: 'Search students, staff, fees…',
          hintStyle: TextStyle(color: t.grayLt, fontSize: 13.5),
          prefixIcon: Icon(Icons.search_rounded, size: 18, color: t.gray),
          prefixIconConstraints: const BoxConstraints(minWidth: 40),
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(t.radius),
            borderSide: BorderSide(color: t.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(t.radius),
            borderSide: BorderSide(color: t.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(t.radius),
            borderSide: BorderSide(color: t.royal, width: 1.4),
          ),
        ),
      ),
    );
  }
}

/// Fee-collection trend card, restyled to match the "Learning Activity"
/// reference layout: title + legend top-left, a period dropdown top-right,
/// two smooth curves (Collected / Billed) each with their own soft gradient
/// fill under the line, and dotted horizontal gridlines. The chart area
/// expands to fill whatever height the card is given (see [build]) so the
/// whole dashboard can compress to one screen without scrolling.
/// Fixed purple/orange pair for the fee chart, independent of the app's
/// blue-leaning `royal`/`goldDark` tokens — matches the reference design.
const Color _feeCollectedColor = Color(0xFF7C5CFC);
const Color _feeBilledColor = Color(0xFFFB923C);

class _FeeCollectionCard extends StatelessWidget {
  const _FeeCollectionCard({required this.feeCollectionSeries});

  final List<MonthlyFeePoint> feeCollectionSeries;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;

    final collectedSpots = <FlSpot>[];
    final billedSpots = <FlSpot>[];
    for (var i = 0; i < feeCollectionSeries.length; i++) {
      collectedSpots.add(
        FlSpot(i.toDouble(), feeCollectionSeries[i].collectedAmount),
      );
      billedSpots.add(
        FlSpot(i.toDouble(), feeCollectionSeries[i].billedAmount),
      );
    }

    double maxVal = 0;
    for (final p in feeCollectionSeries) {
      if (p.collectedAmount > maxVal) maxVal = p.collectedAmount;
      if (p.billedAmount > maxVal) maxVal = p.billedAmount;
    }
    final maxY = maxVal <= 0 ? 100.0 : maxVal * 1.15;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fee Collection Activity',
                      style: TextStyle(
                        color: t.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _LegendDot(
                          color: _feeCollectedColor,
                          label: 'Collected',
                        ),
                        const SizedBox(width: 14),
                        _LegendDot(color: _feeBilledColor, label: 'Billed'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Pill-shaped period dropdown, matching the reference's
              // rounded-outline "Semester 1" selector in the top-right.
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: t.surface,
                  border: Border.all(color: t.border),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Academic Year',
                      style: TextStyle(
                        color: t.text,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.keyboard_arrow_down_rounded,
                        color: t.gray, size: 18),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxY,
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: t.border,
                    strokeWidth: 1,
                    dashArray: const [4, 4], // dotted gridlines
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      interval: maxY / 4,
                      getTitlesWidget: (value, meta) => Text(
                        value == 0 ? '0' : '${(value / 1000).round()}k',
                        style: TextStyle(color: t.grayLt, fontSize: 10),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      reservedSize: 22,
                      getTitlesWidget: (value, meta) {
                        final i = value.round();
                        if (i < 0 || i >= feeCollectionSeries.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            feeCollectionSeries[i].label,
                            style: TextStyle(color: t.grayLt, fontSize: 11),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => t.navy,
                    getTooltipItems: (spots) => [
                      for (final s in spots)
                        LineTooltipItem(
                          formatPkr(s.y),
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
                // Billed drawn first (so Collected's fill sits visually on
                // top where the two overlap, same layering as the
                // reference's purple-over-orange look), each with its own
                // soft gradient fill down to the baseline.
                lineBarsData: [
                  LineChartBarData(
                    spots: billedSpots,
                    isCurved: true,
                    curveSmoothness: 0.55,
                    preventCurveOverShooting: true,
                    color: _feeBilledColor,
                    barWidth: 3,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          _feeBilledColor.withValues(alpha: 0.22),
                          _feeBilledColor.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                  LineChartBarData(
                    spots: collectedSpots,
                    isCurved: true,
                    curveSmoothness: 0.55,
                    preventCurveOverShooting: true,
                    color: _feeCollectedColor,
                    barWidth: 3.2,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          _feeCollectedColor.withValues(alpha: 0.24),
                          _feeCollectedColor.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Fee Status',
            style: TextStyle(
              color: t.text,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          // Fill the remaining card height: the donut scales with the space it
          // gets (so the card never looks empty when the chart pair is tall, and
          // never overflows when it's short) and the legend is centered beside
          // it. Bounded height comes from the Expanded chart-pair slot.
          // Vertically-center the donut + legend cluster in whatever height the
          // card gets. On a tall screen it sits centered (clean, intentional)
          // rather than stretched with dead space; on a short one the donut
          // scales down so it never overflows.
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                final region = c.maxHeight.isFinite ? c.maxHeight : 120.0;
                // Never floor the donut above the height we actually have —
                // a 56px minimum inside a 55.6px slot is exactly the kind of
                // sub-pixel overflow that trips the debug banner.
                final donut = math
                    .min(math.min(region, c.maxWidth * 0.40), 128.0)
                    .clamp(0.0, region);
                // Legend gaps give way before the rows do, so the three
                // Paid/Pending/Overdue lines still fit a squeezed card.
                final gap = ((region - 3 * _legendRowHeight) / 2).clamp(
                  0.0,
                  14.0,
                );
                return Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: donut,
                        height: donut,
                        child: _DonutChart(
                          values: [
                            breakdown.paidCount.toDouble(),
                            breakdown.pendingCount.toDouble(),
                            breakdown.overdueCount.toDouble(),
                          ],
                          colors: [t.royal, t.amber, t.red],
                          centerLabel: 'challans',
                          strokeWidth: (donut * 0.17).clamp(9.0, 18.0),
                        ),
                      ),
                      const SizedBox(width: 18),
                      Flexible(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _FeeStatusLegendRow(
                              color: t.royal,
                              label: 'Paid',
                              count: breakdown.paidCount,
                            ),
                            SizedBox(height: gap),
                            _FeeStatusLegendRow(
                              color: t.amber,
                              label: 'Pending',
                              count: breakdown.pendingCount,
                            ),
                            SizedBox(height: gap),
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
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Measured laid-out height of one [_FeeStatusLegendRow]. Used to work out how
/// much room is left for the gaps between the three rows.
const double _legendRowHeight = 20;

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

/// Ring/donut chart built with a CustomPainter — no chart package dependency.
/// Draws one arc segment per value, starting at 12 o'clock, clockwise.
///
/// The ring sweeps open once on first build and the centre total counts up with
/// it. [TweenAnimationBuilder] with a constant `end` animates on entry and then
/// stays put, so a provider tick re-rendering the card does not replay it.
class _DonutChart extends StatelessWidget {
  const _DonutChart({
    required this.values,
    required this.colors,
    required this.centerLabel,
    this.strokeWidth = 16,
  });

  final List<double> values;
  final List<Color> colors;

  /// Caption under the centre total, e.g. `challans`.
  final String centerLabel;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final total = values.fold<double>(0, (a, b) => a + b);
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) => CustomPaint(
          painter: _DonutChartPainter(
            values: values,
            colors: colors,
            strokeWidth: strokeWidth,
            backgroundColor: t.border2,
            progress: progress,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _thousands((total * progress).round()),
                  maxLines: 1,
                  style: AppFont.display(
                    TextStyle(
                      color: t.text,
                      fontSize: strokeWidth * 1.45,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  centerLabel,
                  maxLines: 1,
                  style: TextStyle(
                    color: t.grayLt,
                    fontSize: strokeWidth * 0.52,
                    height: 1,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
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
    required this.progress,
  });

  final List<double> values;
  final List<Color> colors;
  final double strokeWidth;
  final Color backgroundColor;

  /// 0..1 sweep of the whole ring, driven by the entry animation.
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (a, b) => a + b);
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );

    // Track: a hairline-thin base ring rather than a full-width one. At full
    // stroke it read as a fourth grey segment competing with the data; inset
    // and thinned it reads as the groove the ring sits in.
    final trackPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * 0.55
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, trackPaint);

    if (total <= 0 || progress <= 0) return;

    // Rounded caps overlap at the joins, so segments are drawn largest-last —
    // otherwise a small segment's cap is buried under its neighbour and the
    // ring looks like it has fewer bands than the legend lists.
    final order = [for (var i = 0; i < values.length; i++) i]
      ..sort((a, b) => values[b].compareTo(values[a]));

    // Where each segment starts, in draw-independent order.
    final starts = <int, double>{};
    var cursor = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      starts[i] = cursor;
      cursor += (values[i] / total) * 2 * math.pi;
    }

    for (final i in order) {
      if (values[i] <= 0) continue;
      final sweep = (values[i] / total) * 2 * math.pi * progress;
      if (sweep <= 0) continue;
      final base = colors[i % colors.length];
      // A sweep gradient across the segment's own arc gives the band depth —
      // it catches light at its leading edge the way a physical ring would,
      // instead of reading as flat vector fill.
      final shader = SweepGradient(
        startAngle: starts[i]!,
        endAngle: starts[i]! + math.max(sweep, 0.001),
        colors: [
          Color.lerp(base, Colors.white, 0.28)!,
          base,
          Color.lerp(base, Colors.black, 0.12)!,
        ],
        stops: const [0.0, 0.55, 1.0],
        transform: GradientRotation(starts[i]!),
      ).createShader(rect);

      final segmentPaint = Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      // Inset the ends so the rounded caps of adjacent bands don't merge into
      // one continuous ring. Skipped when a single band owns the whole circle.
      final gap = values.where((v) => v > 0).length > 1 ? 0.055 : 0.0;
      final drawSweep = (sweep - gap).clamp(0.0, sweep);
      if (drawSweep <= 0) continue;
      canvas.drawArc(rect, starts[i]! + gap / 2, drawSweep, false, segmentPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.values != values ||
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
              color: t.grayLt,
              fontSize: 10,
              height: 1,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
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
      constraints: const BoxConstraints(maxWidth: 320),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _monthNames[_visibleMonth.month - 1],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFont.display(
                          TextStyle(
                            color: t.text,
                            fontSize: 16,
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      Text(
                        '${_visibleMonth.year}',
                        style: TextStyle(
                          color: t.grayLt,
                          fontSize: 11,
                          height: 1.2,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _CalNavButton(
                      icon: Icons.chevron_left_rounded,
                      onTap: () => _shift(-1),
                    ),
                    const SizedBox(width: 6),
                    _CalNavButton(
                      icon: Icons.chevron_right_rounded,
                      onTap: () => _shift(1),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Fixed cell size (not width-relative aspect ratio) — each day
            // cell is always ~34x22px regardless of how wide the parent slot
            // is, so there's no scenario where this grid can stretch out.
            // PERF: this used to be a `shrinkWrap: true` GridView.builder.
            // For a static 7-wide grid that costs a Scrollable + viewport +
            // sliver-grid layout pass (and shrinkWrap lays everything out
            // twice) — it measured as the single most expensive widget on the
            // dashboard by a wide margin. The cells are already built eagerly,
            // so the builder bought nothing. Plain rows do the same job.
            for (var row = 0; row * 7 < cells.length; row++)
              SizedBox(
                // The header row of weekday initials needs less height than the
                // day cells, which now carry a tap target rather than just a
                // glyph.
                height: row == 0 ? 18 : 30,
                child: Row(
                  children: [
                    for (var col = 0; col < 7; col++)
                      Expanded(
                        child: row * 7 + col < cells.length
                            ? cells[row * 7 + col]
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            // The selected day gets a real strip rather than one line of muted
            // prose: a tinted panel carrying the event's own category colour, so
            // the same colour that marked the dot in the grid explains itself
            // here. A day with nothing on it stays deliberately flat.
            _CalendarSelectionStrip(
              label: selectedLabel,
              event: selectedEvent,
              tone: selectedEvent == null
                  ? null
                  : _colorFor(selectedEvent.type, t),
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

    // PERF: plain gesture handling rather than InkWell. There are 42 of these
    // and each InkWell registers ink machinery with the enclosing Material —
    // measurable on a card this dense, for a ripple that is invisible inside
    // an 18px cell anyway.
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          // Today is a solid brand chip; a selected other-day is an outlined
          // one. A day that merely carries an event gets a faint wash, so the
          // month reads as "these are the busy days" before you tap anything.
          color: filled
              ? t.royal
              : (dotColor != null
                    ? dotColor!.withValues(alpha: 0.09)
                    : Colors.transparent),
          borderRadius: BorderRadius.circular(9),
          border: outlined ? Border.all(color: t.royal, width: 1.4) : null,
          boxShadow: filled
              ? [
                  BoxShadow(
                    color: t.royal.withValues(alpha: 0.34),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                    spreadRadius: -3,
                  ),
                ]
              : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              '$day',
              style: TextStyle(
                color: filled
                    ? Colors.white
                    : (outlined ? t.royal : (dotColor ?? t.text)),
                fontSize: 12.5,
                height: 1,
                fontWeight: (filled || outlined || dotColor != null)
                    ? FontWeight.w700
                    : FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (dotColor != null)
              Positioned(
                bottom: 3,
                child: Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: filled ? Colors.white : dotColor,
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

/// The panel under the month grid describing whichever day is selected. Carries
/// the event's category colour so the dot in the grid and the explanation below
/// it are visibly the same thing.
class _CalendarSelectionStrip extends StatelessWidget {
  const _CalendarSelectionStrip({
    required this.label,
    required this.event,
    required this.tone,
  });

  final String label;
  final _CalendarEvent? event;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final e = event;
    final c = tone ?? t.grayLt;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: e == null ? t.bg2 : c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: e == null ? t.border : c.withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 26,
            decoration: BoxDecoration(
              color: e == null ? t.border2 : c,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: t.text,
                    fontSize: 11.5,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  e?.title ?? 'No events scheduled',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: e == null ? t.grayLt : c,
                    fontSize: 11,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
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
        width: 26,
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: t.royal.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(icon, size: 16, color: t.royal),
      ),
    );
  }
}

/// Scales a series to 0..1 for a decorative sparkline. A flat or empty series
/// returns a gentle mid-line so the card still shows something.
List<double> _normalize(List<double> values) {
  if (values.length < 2) return const [0.5, 0.5];
  final min = values.reduce((a, b) => a < b ? a : b);
  final max = values.reduce((a, b) => a > b ? a : b);
  final span = max - min;
  if (span <= 0) return List.filled(values.length, 0.5);
  return [for (final v in values) (v - min) / span];
}

