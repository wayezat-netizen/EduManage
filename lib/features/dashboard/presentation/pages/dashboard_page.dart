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
import '../../../testing/domain/entities/test_submission.dart';
import '../../../testing/presentation/controllers/test_submission_providers.dart';
import '../../../exams/presentation/controllers/leaderboard_providers.dart';
import '../../domain/entities/admin_dashboard_summary.dart';
import '../../domain/entities/fee_status_breakdown.dart';
import '../../domain/entities/monthly_fee_point.dart';
import '../controllers/admin_dashboard_controller.dart';
import '../controllers/dashboard_providers.dart';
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
    final admissions = ref.watch(recentAdmissionsProvider);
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
          value: _pkr(summary.feesCollected),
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
      primaryChart: _FeeCollectionCard(series: summary.feeCollectionSeries),
      secondaryChart: _FeeStatusCard(breakdown: summary.feeStatusBreakdown),
      tableCard: _RecentAdmissionsCard(admissions: admissions),
      // Right rail: compact calendar on top, then today's schedule as the
      // flexible member that fills the remaining rail height.
      rail: [
        const CalendarCard(),
        const _RecentRemarksCard(),
        const _TopStudentsCard(),
        ScheduleCard(
          title: "Today's Schedule",
          onViewAll: () => context.go('/admin/timetable'),
          entries: [
            ScheduleEntry(
              initials: 'SM',
              title: 'Staff sync — Exams',
              time: '09:00 – 10:00 AM',
              color: t.green,
              trailingIcon: Icons.event_note_rounded,
            ),
            ScheduleEntry(
              initials: 'AK',
              title: 'Fee committee review',
              time: '11:30 – 12:30 PM',
              color: t.violet,
              trailingIcon: Icons.groups_rounded,
            ),
            ScheduleEntry(
              initials: 'PB',
              title: 'Parent–Teacher meeting',
              time: '02:00 – 04:00 PM',
              color: t.amber,
              trailingIcon: Icons.timer_outlined,
            ),
            ScheduleEntry(
              initials: 'RT',
              title: 'Transport route audit',
              time: '04:30 – 05:00 PM',
              color: t.royal,
              trailingIcon: Icons.schedule_rounded,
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

/// Fee-collection trend card. The chart area expands to fill whatever height
/// the card is given (see [build]) so the whole dashboard can compress to one
/// screen without scrolling.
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
          // Fills whatever height the card gets so the whole dashboard can
          // compress to one screen without scrolling.
          Expanded(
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

/// Simple ring/donut chart built with a CustomPainter — no chart package
/// dependency required. Draws one arc segment per value, starting at 12
/// o'clock, clockwise.
class _DonutChart extends StatelessWidget {
  const _DonutChart({
    required this.values,
    required this.colors,
    this.strokeWidth = 16,
  });

  final List<double> values;
  final List<Color> colors;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return CustomPaint(
      painter: _DonutChartPainter(
        values: values,
        colors: colors,
        strokeWidth: strokeWidth,
        backgroundColor: t.border2,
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
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Recent Admissions',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: t.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => context.go('/admin/admission'),
                child: Text(
                  'View all',
                  style: TextStyle(
                    color: t.royal,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Compact glance list (not the full AppDataTable, and NOT AsyncView —
          // its loading/empty states are full-page-sized and would balloon this
          // card). Handling the AsyncValue inline keeps the card a small, fixed
          // height in every state so the dashboard fits one non-scrolling
          // screen; the full sortable table is a tap away via "View all".
          admissions.when(
            loading: () => _admissionsPlaceholder(t, 'Loading…'),
            error: (_, _) => _admissionsPlaceholder(t, 'Could not load'),
            data: (list) => list.isEmpty
                ? _admissionsPlaceholder(t, 'No recent admissions')
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final r in list.take(4))
                        _AdmissionRow(registration: r),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _admissionsPlaceholder(AppTokens t, String label) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 18),
    child: Center(
      child: Text(label, style: TextStyle(color: t.gray, fontSize: 12.5)),
    ),
  );
}

/// One row in the dashboard's Recent Admissions glance — laid out like the
/// design reference: avatar + name, then class · fee, a status badge, the
/// registration date, and an overflow action.
class _AdmissionRow extends StatelessWidget {
  const _AdmissionRow({required this.registration});

  final Registration registration;

  static const _months = [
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

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final r = registration;
    final fee = feeForClassName(r.className);
    final classAndFee = fee != null
        ? '${r.className ?? '—'} · ${_pkr(fee)}'
        : (r.className ?? '—');
    final d = r.createdDate;
    final date = '${d.day} ${_months[d.month - 1]} ${d.year}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Avatar.forName('${r.firstName} ${r.lastName}', size: 30),
          const SizedBox(width: 11),
          Expanded(
            flex: 3,
            child: Text(
              '${r.firstName} ${r.lastName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: t.text,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              classAndFee,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: t.gray, fontSize: 12),
            ),
          ),
          const SizedBox(width: 12),
          StatusBadge.forStatus(r.status),
          const SizedBox(width: 12),
          SizedBox(
            width: 82,
            child: Text(
              date,
              maxLines: 1,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: t.grayLt, fontSize: 11.5),
            ),
          ),
          IconButton(
            icon: Icon(Icons.more_vert_rounded, size: 17, color: t.grayLt),
            tooltip: 'Open in Admissions',
            visualDensity: VisualDensity.compact,
            onPressed: () => context.go('/admin/admission'),
          ),
        ],
      ),
    );
  }
}

/// Recent-graded-tests feed: shows the latest test submissions across the
/// school that a teacher has marked, with student/subject/marks/remarks —
/// a quick cross-module glance for admins.
class _RecentRemarksCard extends ConsumerWidget {
  const _RecentRemarksCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final gradedAsync = ref.watch(recentGradedSubmissionsProvider);

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Recent Test Remarks',
              style: TextStyle(
                  color: t.text, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          gradedAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Center(
                  child: SizedBox(
                      width: 16, height: 16, child: CircularProgressIndicator())),
            ),
            error: (_, _) => Text('Could not load',
                style: TextStyle(color: t.gray, fontSize: 11)),
            data: (subs) {
              if (subs.isEmpty) {
                return Text('No graded tests yet.',
                    style: TextStyle(color: t.gray, fontSize: 11.5));
              }
              return Column(
                children: [
                  for (final s in subs.take(4)) _RemarkRow(s: s),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RemarkRow extends StatelessWidget {
  const _RemarkRow({required this.s});

  final TestSubmission s;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Avatar.forName(s.studentName, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${s.studentName} · ${s.subjectName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: t.text, fontSize: 11.5, fontWeight: FontWeight.w600)),
                Text(
                  '${s.marksObtained?.toStringAsFixed(0)}/${s.maxMarks.toStringAsFixed(0)}'
                  '${s.remarks != null && s.remarks!.isNotEmpty ? " — ${s.remarks}" : ""}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: t.gray, fontSize: 10.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// School-wide Top Students glance card: top 5 scorers across each class's
/// most recent exam, reusing the shared leaderboard providers.
class _TopStudentsCard extends ConsumerWidget {
  const _TopStudentsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final topAsync = ref.watch(schoolTopStudentsProvider);

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Top Students',
              style: TextStyle(
                  color: t.text, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          topAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Center(
                  child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator())),
            ),
            error: (_, _) => Text('Could not load',
                style: TextStyle(color: t.gray, fontSize: 11)),
            data: (entries) {
              if (entries.isEmpty) {
                return Text('No exam results yet.',
                    style: TextStyle(color: t.gray, fontSize: 11.5));
              }
              return Column(
                children: [
                  for (final e in entries.take(5)) _TopStudentRow(entry: e),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TopStudentRow extends StatelessWidget {
  const _TopStudentRow({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            child: Text('#${entry.rank}',
                style: TextStyle(
                    color: t.gray, fontSize: 11, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 6),
          Avatar.forName(entry.result.studentName, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${entry.result.studentName} · ${entry.className}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: t.text,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600)),
                Text(
                    '${entry.result.percentage.toStringAsFixed(0)}% · Grade ${entry.result.grade}',
                    style: TextStyle(color: t.gray, fontSize: 10.5)),
              ],
            ),
          ),
        ],
      ),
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
            const SizedBox(height: 4),
            // Fixed cell size (not width-relative aspect ratio) — each day
            // cell is always ~34x22px regardless of how wide the parent slot
            // is, so there's no scenario where this grid can stretch out.
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisExtent: 18,
              ),
              itemCount: cells.length,
              itemBuilder: (_, i) => cells[i],
            ),
            const SizedBox(height: 4),
            // Compact selected-day line (no legend / boxed strip — the
            // reference calendar is just the month grid with event dots).
            Text(
              selectedEvent != null
                  ? '$selectedLabel · ${selectedEvent.title}'
                  : '$selectedLabel · No events',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selectedEvent != null ? t.royal : t.gray,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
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
          color: t.royal.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 12, color: t.royal),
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