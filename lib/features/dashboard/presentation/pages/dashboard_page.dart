/// Admin dashboard — school-wide KPIs (students, staff, attendance, fees,
/// admissions, notices) plus visual stats, quick actions, trends, a live
/// activity/notices feed, and a notification dropdown.
///
/// Reads [AdminDashboardSummary] via the controller; renders loading / error /
/// data states (screen DoD).
///
/// NOTE 1: Quick Action routes below (`_Routes.*`) are placeholders matching
/// common go_router naming conventions used elsewhere in this app. Swap them
/// for your real Add Student / Add Teacher / Notice Board route paths — or
/// share those pages and they can be wired in exactly.
///
/// NOTE 2: `_mockActivity`, `_mockNotices` and `_mockWeeklyTrend` are
/// placeholder in-memory data (matching the Phase 1 mock-data-layer pattern
/// used elsewhere in the app). Swap `_ActivityNoticesCard` / `_TrendChartCard`
/// for real providers once you have `RecentActivity` / `Notice` entities and
/// a weekly-attendance (or admissions) time series from the backend.
///
/// NOTE 3: Charts (`_TrendChartCard`, `_MiniDonut`, `_DashArcGauge`) are all
/// hand-drawn with CustomPainter — no chart package dependency was added, so
/// this drops in without touching pubspec.yaml. If the app already has
/// `fl_chart` or similar elsewhere, these can be swapped 1:1.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/admin_dashboard_summary.dart';
import '../controllers/admin_dashboard_controller.dart';

/// Prototype accent palette (see reference mock). Swap these for real
/// AppTokens entries once you're happy with the look — kept local for now
/// so nothing else in the app is affected.
class _Proto {
  static const indigo = Color(0xFF6366F1);
  static const violet = Color(0xFF8B5CF6);
  static const pink = Color(0xFFEC4899);
  static const blue = Color(0xFF3B82F6);
  static const green = Color(0xFF10B981);
  static const amber = Color(0xFFF59E0B);
  static const teal = Color(0xFF14B8A6);
  static const red = Color(0xFFEF4444);
  static const navy = Color(0xFF10173F);
  static const navyLight = Color(0xFF1D2760);
}

class _Routes {
  static const addStudent = '/admin/students/new';
  static const addTeacher = '/admin/staff/new';
  static const takeAttendance = '/admin/attendance';
  static const collectFees = '/admin/fees/collect';
  static const createNotice = '/admin/notices/new';
  static const generateReport = '/admin/reports';
  static const noticeBoard = '/admin/notices';
}

// ---------------------------------------------------------------------------
// MOCK DATA — replace with real providers/entities when ready.
// ---------------------------------------------------------------------------

class _ActivityItem {
  const _ActivityItem(this.icon, this.color, this.title, this.time);
  final IconData icon;
  final Color color;
  final String title;
  final String time;
}

class _NoticeItem {
  const _NoticeItem(this.title, this.audience, this.time, this.pinned);
  final String title;
  final String audience;
  final String time;
  final bool pinned;
}

const _mockActivity = [
  _ActivityItem(Icons.person_add_rounded, _Proto.blue,
      'New student Ayesha Khan enrolled in Grade 9-A', '12m ago'),
  _ActivityItem(Icons.payments_rounded, _Proto.green,
      'Fee voucher #FV-2291 marked as paid', '48m ago'),
  _ActivityItem(Icons.event_available_rounded, _Proto.indigo,
      'Attendance submitted for Grade 6-B', '1h ago'),
  _ActivityItem(Icons.grading_rounded, _Proto.violet,
      'Mid-term marks uploaded for Physics — Grade 10', '2h ago'),
  _ActivityItem(Icons.campaign_rounded, _Proto.amber,
      'Notice "Sports Day Schedule" published', '3h ago'),
];

const _mockNotices = [
  _NoticeItem('Sports Day — Schedule & Rules', 'All Staff & Students',
      'Today', true),
  _NoticeItem('Mid-Term Result Cards Ready', 'Parents', 'Yesterday', true),
  _NoticeItem('Staff Meeting — Room 204, 3 PM', 'Teachers', '2 days ago',
      false),
  _NoticeItem('Fee Deadline Reminder — 25th', 'Parents', '3 days ago', false),
];

/// Weekly attendance % (Mon → Sun) — placeholder series for the trend chart.
/// Swap for a real `List<double>` off `AdminDashboardSummary` (or a
/// dedicated weekly-attendance provider) once that data exists.
const _mockWeeklyTrend = [78.0, 82.0, 75.0, 88.0, 91.0, 65.0, 40.0];
const _weekLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Per-class attendance % across the school week — replaces the old generic
/// "Order By Time" e-commerce heatmap with something an admin actually
/// needs: which class is under-attending, and on which day.
class _ClassAttendanceRow {
  const _ClassAttendanceRow(this.className, this.byDay);
  final String className;

  /// Mon–Fri attendance %, 0–100. Sat/Sun are treated as non-school days.
  final List<double> byDay;
}

const _classAttendanceDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

const _mockClassAttendance = [
  _ClassAttendanceRow('Grade 6', [92, 90, 88, 94, 91]),
  _ClassAttendanceRow('Grade 7', [88, 85, 90, 87, 89]),
  _ClassAttendanceRow('Grade 8', [95, 93, 96, 94, 92]),
  _ClassAttendanceRow('Grade 9', [78, 82, 74, 80, 76]),
  _ClassAttendanceRow('Grade 10', [90, 91, 89, 93, 90]),
];

/// Upcoming exams & school events — feeds the sidebar card in the left
/// column. Swap for a real `SchoolEvent` entity + provider once available.
class _EventItem {
  const _EventItem({
    required this.title,
    required this.day,
    required this.month,
    required this.daysAway,
    required this.color,
    required this.icon,
  });

  final String title;
  final String day;
  final String month;
  final int daysAway;
  final Color color;
  final IconData icon;
}

const _mockUpcomingEvents = [
  _EventItem(
    title: 'Mid-Term Exams — Grade 9 & 10',
    day: '21',
    month: 'Jul',
    daysAway: 6,
    color: _Proto.red,
    icon: Icons.edit_note_rounded,
  ),
  _EventItem(
    title: 'Sports Day',
    day: '25',
    month: 'Jul',
    daysAway: 10,
    color: _Proto.amber,
    icon: Icons.sports_soccer_rounded,
  ),
  _EventItem(
    title: 'Parent-Teacher Meeting',
    day: '29',
    month: 'Jul',
    daysAway: 14,
    color: _Proto.indigo,
    icon: Icons.groups_rounded,
  ),
  _EventItem(
    title: 'Annual Science Fair',
    day: '03',
    month: 'Aug',
    daysAway: 19,
    color: _Proto.teal,
    icon: Icons.science_rounded,
  ),
];

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  bool _notificationsOpen = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final user = ref.watch(authControllerProvider).valueOrNull;
    final summary = ref.watch(adminDashboardControllerProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Decorative ambient gradient blobs — purely visual, ignored by
          // hit-testing so they never block scroll/taps.
          const Positioned.fill(child: IgnorePointer(child: _AmbientBlobs())),

          SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. TOP HEADER PANEL — fades + slides in on first mount.
                _EntranceFade(child: _buildHeader(context, user, t)),
                const SizedBox(height: 24),

                // 2. MAIN STATE DISPATCHER
                summary.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.only(top: 120),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, _) => EmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Could not load the dashboard',
                    message:
                        error is Failure ? error.message : error.toString(),
                    action: FilledButton(
                      onPressed: () =>
                          ref.invalidate(adminDashboardControllerProvider),
                      child: const Text('Retry'),
                    ),
                  ),
                  data: (s) => _DashboardLayout(summary: s),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, user, AppTokens t) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Greeting & Subtitle
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [_Proto.indigo, _Proto.pink],
                    ).createShader(bounds),
                    child: Text(
                      '${_greeting()}, ${user?.fullName ?? 'Admin'}!',
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text('👋', style: TextStyle(fontSize: 24)),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                "Here's what's happening at your school today.",
                style: TextStyle(color: t.gray, fontSize: 14),
              ),
            ],
          ),
        ),

        // Search bar — glows on focus.
        const _SearchBar(),
        const SizedBox(width: 16),

        // Notification bell with dropdown panel.
        _NotificationBell(
          open: _notificationsOpen,
          onToggle: () =>
              setState(() => _notificationsOpen = !_notificationsOpen),
        ),
        const SizedBox(width: 12),

        // Live date/time chip.
        const _LiveDateChip(),
      ],
    );
  }

  static String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning';
    if (h < 17) return 'Good Afternoon';
    return 'Good Evening';
  }
}

/// Fades + gently slides its child up on first build. Used for one-shot
/// entrance transitions (header, top-level sections) without needing a
/// dedicated AnimationController wired into the parent's lifecycle.
class _EntranceFade extends StatefulWidget {
  const _EntranceFade({
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 450),
    this.offsetY = 12,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offsetY;

  @override
  State<_EntranceFade> createState() => _EntranceFadeState();
}

class _EntranceFadeState extends State<_EntranceFade> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: widget.duration,
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : Offset(0, widget.offsetY / 100),
        duration: widget.duration,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Two soft, blurred gradient circles that drift very slowly in the
/// background — gives the page depth without being distracting.
class _AmbientBlobs extends StatefulWidget {
  const _AmbientBlobs();

  @override
  State<_AmbientBlobs> createState() => _AmbientBlobsState();
}

class _AmbientBlobsState extends State<_AmbientBlobs>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final dx = math.sin(_c.value * math.pi) * 20;
        final dy = math.cos(_c.value * math.pi) * 16;
        return Stack(
          children: [
            Positioned(
              top: -80 + dy,
              right: -60 + dx,
              child: _blob(320, [_Proto.indigo, _Proto.pink], 0.10),
            ),
            Positioned(
              bottom: -100 - dy,
              left: -80 - dx,
              child: _blob(280, [_Proto.blue, _Proto.teal], 0.08),
            ),
          ],
        );
      },
    );
  }

  Widget _blob(double size, List<Color> colors, double alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            colors.first.withValues(alpha: alpha),
            colors.last.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}

/// Search field that grows a colored glow border on focus.
class _SearchBar extends StatefulWidget {
  const _SearchBar();

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  final _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() => setState(() => _focused = _focusNode.hasFocus));
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 280,
      height: 40,
      decoration: BoxDecoration(
        color: t.bg2,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _focused
              ? _Proto.indigo.withValues(alpha: 0.7)
              : Colors.transparent,
          width: 1.5,
        ),
        boxShadow: _focused
            ? [
                BoxShadow(
                  color: _Proto.indigo.withValues(alpha: 0.25),
                  blurRadius: 16,
                  spreadRadius: 1,
                ),
              ]
            : [],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Icon(Icons.search_rounded,
              color: _focused ? _Proto.indigo : t.gray, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              focusNode: _focusNode,
              decoration: InputDecoration(
                hintText: 'Search (Ctrl+/)',
                hintStyle: TextStyle(
                  color: t.gray.withValues(alpha: 0.6),
                  fontSize: 13,
                ),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Notification bell + animated dropdown of recent alerts.
class _NotificationBell extends StatelessWidget {
  const _NotificationBell({required this.open, required this.onToggle});

  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Stack(
                children: [
                  Icon(Icons.notifications_none_rounded, color: t.text),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: _Proto.pink,
                        shape: BoxShape.circle,
                      ),
                      constraints:
                          const BoxConstraints(minWidth: 14, minHeight: 14),
                      child: const Text(
                        '3',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 48,
          right: 0,
          child: AnimatedSlide(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            offset: open ? Offset.zero : const Offset(0, -0.1),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 180),
              opacity: open ? 1 : 0,
              child: IgnorePointer(
                ignoring: !open,
                child: Container(
                  width: 300,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: t.bg2,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: _Proto.indigo.withValues(alpha: 0.25)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        child: Text('Notifications',
                            style: TextStyle(
                                color: t.text,
                                fontWeight: FontWeight.w700,
                                fontSize: 13)),
                      ),
                      const Divider(height: 12),
                      ..._mockActivity.take(3).map(
                            (a) => ListTile(
                              dense: true,
                              leading: Icon(a.icon, color: a.color, size: 20),
                              title: Text(a.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      color: t.text, fontSize: 12.5)),
                              subtitle: Text(a.time,
                                  style: TextStyle(color: t.gray, fontSize: 11)),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Small date chip that ticks over every minute on its own.
class _LiveDateChip extends StatefulWidget {
  const _LiveDateChip();

  @override
  State<_LiveDateChip> createState() => _LiveDateChipState();
}

class _LiveDateChipState extends State<_LiveDateChip> {
  late DateTime _now = DateTime.now();
  late final Timer _timer;

  static const _weekdays = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'
  ];
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String get _label {
    final wd = _weekdays[_now.weekday - 1];
    final mo = _months[_now.month - 1];
    final h12 = _now.hour % 12 == 0 ? 12 : _now.hour % 12;
    final min = _now.minute.toString().padLeft(2, '0');
    final ampm = _now.hour >= 12 ? 'PM' : 'AM';
    return '$wd, ${_now.day} $mo · $h12:$min $ampm';
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: t.bg2,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: t.gray.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Icon(Icons.calendar_today_rounded, size: 16, color: t.text),
          const SizedBox(width: 8),
          Text(
            _label,
            style: TextStyle(
              color: t.text,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardLayout extends StatefulWidget {
  const _DashboardLayout({required this.summary});

  final AdminDashboardSummary summary;

  @override
  State<_DashboardLayout> createState() => _DashboardLayoutState();
}

class _DashboardLayoutState extends State<_DashboardLayout>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _timeRange = 0; // 0 = Today, 1 = This Week, 2 = This Month

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Animation<double> _fade(double startFraction) => CurvedAnimation(
        parent: _controller,
        curve: Interval(startFraction, 1.0, curve: Curves.easeOut),
      );

  Widget _staggered({required int index, required Widget child}) {
    final fade = _fade(index * 0.08);
    return AnimatedBuilder(
      animation: fade,
      child: child,
      builder: (context, kid) => Opacity(
        opacity: fade.value,
        child: Transform.translate(
          offset: Offset(0, (1 - fade.value) * 16),
          child: kid,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth >= 1100;
    final summary = widget.summary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 0. TIME RANGE SELECTOR
        _staggered(
          index: 0,
          child: _TimeRangeSelector(
            selected: _timeRange,
            onChanged: (i) => setState(() => _timeRange = i),
          ),
        ),
        const SizedBox(height: 16),

        // 1. STAT CARDS ROW (Horizontal Grid)
        _staggered(index: 1, child: _buildStatCardsRow(t, summary)),
        const SizedBox(height: 24),

        // 2. TWO-COLUMN SPLIT GRID
        isWide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 4,
                    child: _staggered(
                      index: 2,
                      child: _buildLeftColumn(t, summary),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    flex: 6,
                    child: _staggered(
                      index: 3,
                      child: _buildRightColumn(t, summary),
                    ),
                  ),
                ],
              )
            : Column(
                children: [
                  _staggered(index: 2, child: _buildLeftColumn(t, summary)),
                  const SizedBox(height: 24),
                  _staggered(index: 3, child: _buildRightColumn(t, summary)),
                ],
              ),
        const SizedBox(height: 24),

        // 3. FULL-WIDTH WEEKLY TREND CHART
        _staggered(index: 4, child: const _TrendChartCard()),
        const SizedBox(height: 24),

        // 4. FULL-WIDTH ACTIVITY / NOTICES FEED
        _staggered(index: 5, child: const _ActivityNoticesCard()),
      ],
    );
  }

  // Four modern styled cards corresponding to the top of the reference
  Widget _buildStatCardsRow(AppTokens t, AdminDashboardSummary summary) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double cardWidth = (constraints.maxWidth - (16 * 3)) / 4;
        final count = constraints.maxWidth < 640
            ? 1
            : (constraints.maxWidth < 1100 ? 2 : 4);
        double widthFor() => count == 4
            ? cardWidth
            : (count == 2
                ? (constraints.maxWidth - 16) / 2
                : constraints.maxWidth);

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _StatCard(
              label: 'Total Students',
              value: summary.totalStudents.toDouble(),
              formatter: (v) => _intComma(v.round()),
              growthText: '↑ 12 this month',
              growthColor: _Proto.green,
              icon: Icons.people_rounded,
              tint: _Proto.blue,
              width: widthFor(),
            ),
            _StatCard(
              label: 'Total Teachers',
              value: summary.totalTeachers.toDouble(),
              formatter: (v) => _intComma(v.round()),
              growthText: '↑ 5 this month',
              growthColor: _Proto.green,
              icon: Icons.co_present_rounded,
              tint: _Proto.green,
              width: widthFor(),
            ),
            _StatCard(
              label: 'Attendance Today',
              value: summary.attendanceTodayPct * 100,
              formatter: (v) => '${v.round()}%',
              growthText: '↑ 4% from yesterday',
              growthColor: _Proto.green,
              icon: Icons.event_available_rounded,
              tint: _Proto.indigo,
              width: widthFor(),
            ),
            _StatCard(
              label: 'Fees Collected (This Month)',
              value: summary.feesCollected,
              formatter: _pkr,
              growthText: '↓ 8% from last month',
              growthColor: _Proto.pink,
              icon: Icons.payments_rounded,
              tint: _Proto.amber,
              width: widthFor(),
            ),
          ],
        );
      },
    );
  }

  // Left Section containing Attendance Arc Gauge & Quick Actions Panel
  Widget _buildLeftColumn(AppTokens t, AdminDashboardSummary summary) {
    return Column(
      children: [
        // Day Stats circular attendance gauge card (dark, matches prototype)
        _HoverGlow(
          glowColor: _Proto.pink,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_Proto.navy, _Proto.navyLight],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Day Stats',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Row(
                      children: [
                        Icon(Icons.remove,
                            size: 16,
                            color: Colors.white.withValues(alpha: 0.5)),
                        const SizedBox(width: 8),
                        Icon(Icons.refresh,
                            size: 16,
                            color: Colors.white.withValues(alpha: 0.5)),
                        const SizedBox(width: 8),
                        Icon(Icons.close,
                            size: 16,
                            color: Colors.white.withValues(alpha: 0.5)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Center(
                  child: _DashArcGauge(
                    value: summary.attendanceTodayPct,
                    size: 180,
                    centerBuilder: (context, animatedPct) => Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.favorite,
                            color: _Proto.pink, size: 28),
                        const SizedBox(height: 4),
                        Text(
                          '${(animatedPct * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Median Ratio',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Quick Actions Grid panel matching the layout reference
        _HoverGlow(
          glowColor: _Proto.indigo,
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quick Actions',
                  style: TextStyle(
                    color: t.text,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.2,
                  children: [
                    _QuickActionButton(
                      icon: Icons.person_add_rounded,
                      label: 'Add Student',
                      color: _Proto.blue,
                      route: _Routes.addStudent,
                    ),
                    _QuickActionButton(
                      icon: Icons.person_add_alt_1_rounded,
                      label: 'Add Teacher',
                      color: _Proto.green,
                      route: _Routes.addTeacher,
                    ),
                    _QuickActionButton(
                      icon: Icons.event_note_rounded,
                      label: 'Take Attendance',
                      color: _Proto.indigo,
                      route: _Routes.takeAttendance,
                    ),
                    _QuickActionButton(
                      icon: Icons.payment_rounded,
                      label: 'Collect Fees',
                      color: _Proto.amber,
                      route: _Routes.collectFees,
                    ),
                    _QuickActionButton(
                      icon: Icons.campaign_rounded,
                      label: 'Create Notice',
                      color: _Proto.violet,
                      route: _Routes.createNotice,
                    ),
                    _QuickActionButton(
                      icon: Icons.bar_chart_rounded,
                      label: 'Generate Report',
                      color: _Proto.teal,
                      route: _Routes.generateReport,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Upcoming Exams & Events — quick-glance sidebar list.
        const _UpcomingEventsCard(),
      ],
    );
  }

  // Right Section containing Website Analytics Card & Weekly Time Heatmap Grid
  Widget _buildRightColumn(AppTokens t, AdminDashboardSummary summary) {
    return Column(
      children: [
        // School analytics banner visual
        _HoverGlow(
          glowColor: _Proto.violet,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [_Proto.indigo, _Proto.violet],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Website Analytics',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Total ${(summary.collectionRate * 100).round()}% Fee Collection Rate',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          _AnalyticMiniMetric(
                            value: summary.collectionRate * 100,
                            formatter: (v) => '${v.round()}%',
                            label: 'Collection',
                          ),
                          const SizedBox(width: 24),
                          _AnalyticMiniMetric(
                            value: summary.feesCollected,
                            formatter: _pkr,
                            label: 'Total Received',
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _AnalyticMiniMetric(
                            value: summary.feesOutstanding,
                            formatter: _pkr,
                            label: 'Outstanding',
                          ),
                          const SizedBox(width: 24),
                          _AnalyticMiniMetric(
                            value: summary.overdueChallans.toDouble(),
                            formatter: (v) => v.round().toString(),
                            label: 'Overdue Challans',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Center(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.85, end: 1),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutBack,
                      builder: (context, scale, child) =>
                          Transform.scale(scale: scale, child: child),
                      // Real donut chart (collected vs outstanding) instead
                      // of the old static pie-outline icon placeholder.
                      child: _MiniDonut(
                        progress: summary.collectionRate,
                        size: 120,
                        thickness: 14,
                        trackColor: Colors.white.withValues(alpha: 0.14),
                        progressGradient: const [Colors.white, _Proto.pink],
                        centerLabel: '${(summary.collectionRate * 100).round()}%',
                        centerSubLabel: 'Collected',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Class-wise Attendance Heatmap — which class is under-attending,
        // and on which day. Replaces the old generic "Order By Time" grid.
        const _ClassAttendanceHeatmapCard(),
      ],
    );
  }
}

/// Rows = classes, columns = weekdays, cells = attendance % — colored on a
/// red → amber → green scale so low-attendance classes/days pop out at a
/// glance. Tap/hover a cell to see the exact value.
class _ClassAttendanceHeatmapCard extends StatefulWidget {
  const _ClassAttendanceHeatmapCard();

  @override
  State<_ClassAttendanceHeatmapCard> createState() =>
      _ClassAttendanceHeatmapCardState();
}

class _ClassAttendanceHeatmapCardState
    extends State<_ClassAttendanceHeatmapCard> {
  (int, int)? _hovered;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final rows = _mockClassAttendance;
    final lowest = rows
        .expand((r) => r.byDay.asMap().entries.map((e) => (r.className, e)))
        .reduce((a, b) => a.$2.value <= b.$2.value ? a : b);

    return _HoverGlow(
      glowColor: _Proto.indigo,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Class-wise Attendance',
                      style: TextStyle(
                        color: t.text,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Lowest: ${lowest.$1} · ${_classAttendanceDays[lowest.$2.key]} · ${lowest.$2.value.round()}%',
                      style: TextStyle(color: _Proto.red, fontSize: 11.5, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                _attendanceLegend(t),
              ],
            ),
            const SizedBox(height: 16),
            Table(
              columnWidths: const {0: FixedColumnWidth(72)},
              children: List.generate(rows.length, (rowIndex) {
                final row = rows[rowIndex];
                return TableRow(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6.0),
                      child: Text(
                        row.className,
                        style: TextStyle(
                          color: t.text,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    ...List.generate(row.byDay.length, (colIndex) {
                      final value = row.byDay[colIndex];
                      return _AttendanceCell(
                        value: value,
                        isHovered: _hovered == (rowIndex, colIndex),
                        delay: Duration(
                            milliseconds: (rowIndex * 5 + colIndex) * 30),
                        onHover: (isHovering) => setState(
                          () => _hovered =
                              isHovering ? (rowIndex, colIndex) : null,
                        ),
                      );
                    }),
                  ],
                );
              }),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(width: 72),
                ..._classAttendanceDays.map(
                  (day) => Expanded(
                    child: Text(
                      day,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: t.gray, fontSize: 11),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _attendanceLegend(AppTokens t) {
    Widget dot(Color c) => Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        );
    Widget item(Color c, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            dot(c),
            Text(label, style: TextStyle(color: t.gray, fontSize: 10.5)),
          ],
        );
    return Row(
      children: [
        item(_Proto.green, '≥90%'),
        const SizedBox(width: 10),
        item(_Proto.amber, '80–89%'),
        const SizedBox(width: 10),
        item(_Proto.red, '<80%'),
      ],
    );
  }
}

/// A single attendance-% cell. Color scales red → amber → green by value;
/// fades/scales in on first build (staggered) and shows the exact % on
/// hover via a lift + tooltip-style label.
class _AttendanceCell extends StatefulWidget {
  const _AttendanceCell({
    required this.value,
    required this.isHovered,
    required this.delay,
    required this.onHover,
  });

  final double value;
  final bool isHovered;
  final Duration delay;
  final ValueChanged<bool> onHover;

  @override
  State<_AttendanceCell> createState() => _AttendanceCellState();
}

class _AttendanceCellState extends State<_AttendanceCell> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  Color get _color {
    if (widget.value >= 90) return _Proto.green;
    if (widget.value >= 80) return _Proto.amber;
    return _Proto.red;
  }

  @override
  Widget build(BuildContext context) {
    final base = _color;
    final alpha = widget.isHovered ? 0.85 : 0.55 + (widget.value / 100) * 0.25;

    return MouseRegion(
      onEnter: (_) => widget.onHover(true),
      onExit: (_) => widget.onHover(false),
      cursor: SystemMouseCursors.click,
      child: AnimatedOpacity(
        opacity: _visible ? 1 : 0,
        duration: const Duration(milliseconds: 350),
        child: AnimatedScale(
          scale: _visible ? (widget.isHovered ? 1.06 : 1.0) : 0.6,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin: const EdgeInsets.all(4),
            height: 32,
            decoration: BoxDecoration(
              color: base.withValues(alpha: alpha),
              borderRadius: BorderRadius.circular(6),
              boxShadow: widget.isHovered
                  ? [
                      BoxShadow(
                        color: base.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : [],
            ),
            alignment: Alignment.center,
            child: Text(
              '${widget.value.round()}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 11.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sidebar card listing upcoming exams and school events, nearest first.
/// Each row fades/slides in with a small stagger, and lifts slightly on
/// hover. Swap `_mockUpcomingEvents` for a real events provider when ready.
class _UpcomingEventsCard extends StatelessWidget {
  const _UpcomingEventsCard();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return _HoverGlow(
      glowColor: _Proto.amber,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Upcoming Exams & Events',
                  style: TextStyle(
                    color: t.text,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Icon(Icons.event_rounded, color: t.gray, size: 18),
              ],
            ),
            const SizedBox(height: 4),
            for (var i = 0; i < _mockUpcomingEvents.length; i++)
              _EventRow(
                event: _mockUpcomingEvents[i],
                delay: Duration(milliseconds: i * 90),
                showDivider: i != _mockUpcomingEvents.length - 1,
              ),
          ],
        ),
      ),
    );
  }
}

class _EventRow extends StatefulWidget {
  const _EventRow({
    required this.event,
    required this.delay,
    required this.showDivider,
  });

  final _EventItem event;
  final Duration delay;
  final bool showDivider;

  @override
  State<_EventRow> createState() => _EventRowState();
}

class _EventRowState extends State<_EventRow> {
  bool _visible = false;
  bool _hovering = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final e = widget.event;

    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: const Duration(milliseconds: 350),
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, 0.15),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovering = true),
          onExit: (_) => setState(() => _hovering = false),
          cursor: SystemMouseCursors.click,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            transform: Matrix4.translationValues(_hovering ? 2 : 0, 0, 0),
            decoration: BoxDecoration(
              color: _hovering ? e.color.withValues(alpha: 0.06) : null,
              borderRadius: BorderRadius.circular(8),
              border: widget.showDivider
                  ? Border(
                      bottom: BorderSide(
                        color: t.gray.withValues(alpha: 0.08),
                      ),
                    )
                  : null,
            ),
            child: Row(
              children: [
                // Date badge.
                Container(
                  width: 42,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: e.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Text(
                        e.day,
                        style: TextStyle(
                          color: e.color,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        e.month,
                        style: TextStyle(
                          color: e.color,
                          fontWeight: FontWeight.w600,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: t.text,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(e.icon, size: 12, color: t.gray),
                          const SizedBox(width: 4),
                          Text(
                            'in ${e.daysAway} days',
                            style: TextStyle(color: t.gray, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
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

/// Pill-style Today / This Week / This Month selector with an animated
/// sliding highlight. Purely visual for now — hook `onChanged` up to your
/// dashboard controller if it supports date-range filtering.
class _TimeRangeSelector extends StatelessWidget {
  const _TimeRangeSelector({required this.selected, required this.onChanged});

  final int selected;
  final ValueChanged<int> onChanged;

  static const _labels = ['Today', 'This Week', 'This Month'];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: t.bg2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: t.gray.withValues(alpha: 0.08)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(_labels.length, (i) {
          final isSelected = i == selected;
          return GestureDetector(
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? _Proto.indigo : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: _Proto.indigo.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : [],
              ),
              child: Text(
                _labels[i],
                style: TextStyle(
                  color: isSelected ? Colors.white : t.gray,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Full-width "Weekly Attendance Trend" line chart — draws itself in on
/// first build, and shows a tooltip-style highlight on hover per point.
class _TrendChartCard extends StatefulWidget {
  const _TrendChartCard();

  @override
  State<_TrendChartCard> createState() => _TrendChartCardState();
}

class _TrendChartCardState extends State<_TrendChartCard> {
  int? _hoverIndex;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final values = _mockWeeklyTrend;
    final avg = values.reduce((a, b) => a + b) / values.length;

    return _HoverGlow(
      glowColor: _Proto.blue,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Weekly Attendance Trend',
                      style: TextStyle(
                        color: t.text,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Avg ${avg.round()}% across the week',
                      style: TextStyle(color: t.gray, fontSize: 12),
                    ),
                  ],
                ),
                Row(
                  children: [
                    _legendDot(_Proto.blue, 'Attendance %'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 180,
              width: double.infinity,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 1100),
                curve: Curves.easeOutCubic,
                builder: (context, progress, _) => LayoutBuilder(
                  builder: (context, constraints) => MouseRegion(
                    onHover: (event) => _updateHover(event.localPosition, constraints.maxWidth),
                    onExit: (_) => setState(() => _hoverIndex = null),
                    child: CustomPaint(
                      size: Size(constraints.maxWidth, constraints.maxHeight),
                      painter: _LineChartPainter(
                        values: values,
                        progress: progress,
                        lineColor: _Proto.blue,
                        fillColors: [
                          _Proto.blue.withValues(alpha: 0.28),
                          _Proto.blue.withValues(alpha: 0.0),
                        ],
                        hoverIndex: _hoverIndex,
                        gridColor: t.gray.withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: _weekLabelsForChart(t),
            ),
          ],
        ),
      ),
    );
  }

  void _updateHover(Offset localPosition, double width) {
    final count = _mockWeeklyTrend.length;
    if (count < 2 || width <= 0) return;
    final step = width / (count - 1);
    final index = (localPosition.dx / step).round().clamp(0, count - 1);
    if (index != _hoverIndex) setState(() => _hoverIndex = index);
  }

  List<Widget> _weekLabelsForChart(AppTokens t) {
    return _weekLabels
        .map(
          (d) => Expanded(
            child: Text(
              d,
              textAlign: TextAlign.center,
              style: TextStyle(color: t.gray, fontSize: 11),
            ),
          ),
        )
        .toList();
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

/// Draws a smooth-ish gradient-filled line chart with an animated draw-in
/// (via [progress], 0 → 1) and an optional highlighted point/tooltip line
/// at [hoverIndex].
class _LineChartPainter extends CustomPainter {
  _LineChartPainter({
    required this.values,
    required this.progress,
    required this.lineColor,
    required this.fillColors,
    required this.gridColor,
    this.hoverIndex,
  });

  final List<double> values;
  final double progress;
  final Color lineColor;
  final List<Color> fillColors;
  final Color gridColor;
  final int? hoverIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final maxV = values.reduce(math.max);
    final minV = values.reduce(math.min);
    final range = (maxV - minV).abs() < 1e-6 ? 1 : (maxV - minV);
    const topPad = 12.0, bottomPad = 4.0;
    final chartH = size.height - topPad - bottomPad;

    // Horizontal grid lines.
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = topPad + chartH * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final count = values.length;
    final step = count > 1 ? size.width / (count - 1) : 0.0;
    Offset pointAt(int i) {
      final normalized = (values[i] - minV) / range;
      final y = topPad + chartH * (1 - normalized);
      return Offset(step * i, y);
    }

    final fullPath = Path()..moveTo(pointAt(0).dx, pointAt(0).dy);
    for (var i = 1; i < count; i++) {
      final p0 = pointAt(i - 1);
      final p1 = pointAt(i);
      final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      fullPath.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
      if (i == count - 1) fullPath.lineTo(p1.dx, p1.dy);
    }

    // Clip to the animated draw-in progress so the line appears to grow
    // left-to-right on first render.
    final metrics = fullPath.computeMetrics().toList();
    final drawPath = Path();
    for (final m in metrics) {
      drawPath.addPath(m.extractPath(0, m.length * progress), Offset.zero);
    }

    // Gradient area fill under the (partially drawn) line.
    final fillPath = Path.from(drawPath)
      ..lineTo(step * (count - 1) * progress, size.height)
      ..lineTo(0, size.height)
      ..close();
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: fillColors,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(drawPath, linePaint);

    // Point dots (only for the portion already drawn).
    final visibleCount = (count * progress).ceil().clamp(0, count);
    for (var i = 0; i < visibleCount; i++) {
      final p = pointAt(i);
      final isHover = hoverIndex == i;
      canvas.drawCircle(
        p,
        isHover ? 5.5 : 3.5,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        p,
        isHover ? 5.5 : 3.5,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = isHover ? 2.5 : 2,
      );
    }

    // Hover crosshair + value tooltip.
    if (hoverIndex != null && hoverIndex! < count) {
      final p = pointAt(hoverIndex!);
      final dashPaint = Paint()
        ..color = lineColor.withValues(alpha: 0.35)
        ..strokeWidth = 1;
      var y = 0.0;
      while (y < size.height) {
        canvas.drawLine(Offset(p.dx, y), Offset(p.dx, math.min(y + 4, size.height)), dashPaint);
        y += 8;
      }

      final label = '${values[hoverIndex!].round()}%';
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final bubbleW = tp.width + 12;
      final bubbleH = tp.height + 8;
      var bubbleX = p.dx - bubbleW / 2;
      bubbleX = bubbleX.clamp(0, size.width - bubbleW);
      final bubbleY = (p.dy - bubbleH - 10).clamp(0, size.height - bubbleH);
      final bubbleRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(bubbleX, bubbleY.toDouble(), bubbleW, bubbleH),
        const Radius.circular(6),
      );
      canvas.drawRRect(bubbleRect, Paint()..color = lineColor);
      tp.paint(canvas, Offset(bubbleX + 6, bubbleY.toDouble() + 4));
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.hoverIndex != hoverIndex ||
      oldDelegate.values != values;
}

/// Compact ring/donut chart — animates its sweep in from 0 on first build.
/// Used for the "collected vs outstanding" visual in the analytics banner.
class _MiniDonut extends StatelessWidget {
  const _MiniDonut({
    required this.progress,
    required this.progressGradient,
    required this.trackColor,
    this.size = 120,
    this.thickness = 14,
    this.centerLabel,
    this.centerSubLabel,
  });

  final double progress; // 0..1
  final List<Color> progressGradient;
  final Color trackColor;
  final double size;
  final double thickness;
  final String? centerLabel;
  final String? centerSubLabel;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress.clamp(0, 1)),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) => SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size(size, size),
              painter: _DonutPainter(
                progress: animated,
                trackColor: trackColor,
                gradientColors: progressGradient,
                thickness: thickness,
              ),
            ),
            if (centerLabel != null)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    centerLabel!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (centerSubLabel != null)
                    Text(
                      centerSubLabel!,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 10.5,
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.progress,
    required this.trackColor,
    required this.gradientColors,
    required this.thickness,
  });

  final double progress;
  final Color trackColor;
  final List<Color> gradientColors;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height).deflate(thickness / 2);
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, trackPaint);

    final sweep = 2 * math.pi * progress;
    final progressPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: -math.pi / 2 + math.max(sweep, 0.001),
        colors: gradientColors,
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2, sweep, false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Full-width card combining a "Recent Activity" feed and a "Notices" feed
/// behind two animated tabs. Tap "View all" to jump to the real Notice
/// Board page (route TBD — share the page and it'll be wired up).
class _ActivityNoticesCard extends StatefulWidget {
  const _ActivityNoticesCard();

  @override
  State<_ActivityNoticesCard> createState() => _ActivityNoticesCardState();
}

class _ActivityNoticesCardState extends State<_ActivityNoticesCard> {
  int _tab = 0; // 0 = Activity, 1 = Notices

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return _HoverGlow(
      glowColor: _Proto.teal,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    _tabChip(t, 'Recent Activity', 0),
                    const SizedBox(width: 8),
                    _tabChip(t, 'Notices', 1),
                  ],
                ),
                TextButton.icon(
                  onPressed: () => context.push(_Routes.noticeBoard),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: const Text('View all'),
                  style: TextButton.styleFrom(foregroundColor: _Proto.indigo),
                ),
              ],
            ),
            const SizedBox(height: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, 0.04),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              ),
              child: _tab == 0
                  ? _activityList(t)
                  : _noticesList(t),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabChip(AppTokens t, String label, int index) {
    final isSelected = _tab == index;
    return GestureDetector(
      onTap: () => setState(() => _tab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? _Proto.teal.withValues(alpha: 0.12) : null,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? _Proto.teal.withValues(alpha: 0.5)
                : t.gray.withValues(alpha: 0.15),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? _Proto.teal : t.gray,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _activityList(AppTokens t) {
    return Column(
      key: const ValueKey('activity'),
      children: _mockActivity
          .map((a) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: a.color.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(a.icon, color: a.color, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(a.title,
                          style: TextStyle(color: t.text, fontSize: 13)),
                    ),
                    Text(a.time,
                        style: TextStyle(color: t.gray, fontSize: 11)),
                  ],
                ),
              ))
          .toList(),
    );
  }

  Widget _noticesList(AppTokens t) {
    return Column(
      key: const ValueKey('notices'),
      children: _mockNotices
          .map((n) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(
                      n.pinned
                          ? Icons.push_pin_rounded
                          : Icons.notifications_none_rounded,
                      color: n.pinned ? _Proto.amber : t.gray,
                      size: 18,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(n.title,
                              style: TextStyle(
                                  color: t.text,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                          Text(n.audience,
                              style: TextStyle(color: t.gray, fontSize: 11)),
                        ],
                      ),
                    ),
                    Text(n.time,
                        style: TextStyle(color: t.gray, fontSize: 11)),
                  ],
                ),
              ))
          .toList(),
    );
  }
}

/// Wraps any panel with an animated glowing outline that lights up in
/// [glowColor] on hover — this is the "outline changes color on hover"
/// effect applied across the dashboard's cards.
class _HoverGlow extends StatefulWidget {
  const _HoverGlow({
    required this.child,
    required this.glowColor,
    this.borderRadius = 16,
  });

  final Widget child;
  final Color glowColor;
  final double borderRadius;

  @override
  State<_HoverGlow> createState() => _HoverGlowState();
}

class _HoverGlowState extends State<_HoverGlow> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _hovering ? -2 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(
            color: _hovering
                ? widget.glowColor.withValues(alpha: 0.55)
                : Colors.transparent,
            width: 1.5,
          ),
          boxShadow: _hovering
              ? [
                  BoxShadow(
                    color: widget.glowColor.withValues(alpha: 0.22),
                    blurRadius: 22,
                    spreadRadius: 1,
                    offset: const Offset(0, 10),
                  ),
                ]
              : [],
        ),
        child: widget.child,
      ),
    );
  }
}

/// Counts a number up from 0 to [value] and hands the animated value to
/// [formatter] on every frame.
class _CountUp extends StatelessWidget {
  const _CountUp({
    required this.value,
    required this.formatter,
    required this.style,
    this.duration = const Duration(milliseconds: 900),
  });

  final double value;
  final String Function(double) formatter;
  final TextStyle style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(formatter(v), style: style),
    );
  }
}

/// Dashed, gradient ring gauge (blue → pink) matching the prototype's
/// "Day Stats" widget. Animates in from empty on first build.
class _DashArcGauge extends StatelessWidget {
  const _DashArcGauge({
    required this.value,
    required this.centerBuilder,
    this.size = 180,
    this.dashCount = 40,
  });

  final double value; // 0..1
  final Widget Function(BuildContext, double animatedValue) centerBuilder;
  final double size;
  final int dashCount;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1)),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) => SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size(size, size),
              painter: _DashArcPainter(
                progress: animatedValue,
                dashCount: dashCount,
              ),
            ),
            centerBuilder(context, animatedValue),
          ],
        ),
      ),
    );
  }
}

class _DashArcPainter extends CustomPainter {
  _DashArcPainter({required this.progress, required this.dashCount});

  final double progress;
  final int dashCount;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 6;
    final filledCount = (dashCount * progress).round();

    for (var i = 0; i < dashCount; i++) {
      final angle = (2 * math.pi / dashCount) * i - math.pi / 2;
      final isFilled = i < filledCount;
      final t = dashCount <= 1 ? 0.0 : i / (dashCount - 1);
      final color = isFilled
          ? Color.lerp(_Proto.blue, _Proto.pink, t)!
          : const Color(0xFFE4E7F5);

      final paint = Paint()
        ..color = color
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round;

      final dir = Offset(math.cos(angle), math.sin(angle));
      final p1 = center + dir * (radius - 7);
      final p2 = center + dir * (radius + 7);
      canvas.drawLine(p1, p2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DashArcPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// KPI card with animated count-up, a colored accent bar, and a gentle
/// hover lift + glowing outline (desktop/web) plus press feedback (touch).
class _StatCard extends StatefulWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.formatter,
    required this.growthText,
    required this.growthColor,
    required this.icon,
    required this.tint,
    required this.width,
  });

  final String label;
  final double value;
  final String Function(double) formatter;
  final String growthText;
  final Color growthColor;
  final IconData icon;
  final Color tint;
  final double width;

  @override
  State<_StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<_StatCard> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _hovering ? -4 : 0, 0)
          ..scale(_hovering ? 1.015 : 1.0),
        transformAlignment: Alignment.center,
        width: widget.width,
        decoration: BoxDecoration(
          color: t.bg2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _hovering
                ? widget.tint.withValues(alpha: 0.55)
                : t.gray.withValues(alpha: 0.08),
            width: _hovering ? 1.5 : 1,
          ),
          boxShadow: _hovering
              ? [
                  BoxShadow(
                    color: widget.tint.withValues(alpha: 0.28),
                    blurRadius: 20,
                    spreadRadius: 1,
                    offset: const Offset(0, 10),
                  ),
                ]
              : [],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: 3, color: widget.tint),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: widget.tint
                          .withValues(alpha: _hovering ? 0.2 : 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: AnimatedRotation(
                      turns: _hovering ? 0.02 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(widget.icon, color: widget.tint, size: 24),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          widget.label,
                          style: TextStyle(
                            color: t.gray,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        _CountUp(
                          value: widget.value,
                          formatter: widget.formatter,
                          style: TextStyle(
                            color: t.text,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.growthText,
                          style: TextStyle(
                            color: widget.growthColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnalyticMiniMetric extends StatelessWidget {
  const _AnalyticMiniMetric({
    required this.value,
    required this.formatter,
    required this.label,
  });

  final double value;
  final String Function(double) formatter;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CountUp(
          value: value,
          formatter: formatter,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style:
              TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 12),
        ),
      ],
    );
  }
}

/// Quick Action tile — hover lift + glowing colored outline + tap
/// navigation. `route` is a go_router path; wire it up to your real Add
/// Student / Add Teacher / etc. screens.
class _QuickActionButton extends StatefulWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.route,
  });

  final IconData icon;
  final String label;
  final Color color;
  final String route;

  @override
  State<_QuickActionButton> createState() => _QuickActionButtonState();
}

class _QuickActionButtonState extends State<_QuickActionButton> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedScale(
        scale: _hovering ? 1.05 : 1.0,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        child: InkWell(
          // TODO: confirm this matches your go_router route for Add Student
          // etc. — swap `widget.route` values in `_Routes` above, or send
          // over the real page/route names to hook them up directly.
          onTap: () => context.push(widget.route),
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            decoration: BoxDecoration(
              color: _hovering ? widget.color.withValues(alpha: 0.1) : t.bg2,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _hovering
                    ? widget.color.withValues(alpha: 0.55)
                    : t.gray.withValues(alpha: 0.05),
                width: _hovering ? 1.5 : 1,
              ),
              boxShadow: _hovering
                  ? [
                      BoxShadow(
                        color: widget.color.withValues(alpha: 0.25),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : [],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(widget.icon, color: widget.color, size: 24),
                const SizedBox(height: 8),
                Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                    color: t.text,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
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

/// Compact PKR formatting with thousands separators (e.g. `Rs 27,000`).
String _pkr(double amount) => 'Rs ${_intComma(amount.round())}';

String _intComma(int n) {
  final whole = n.toString();
  final buf = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) buf.write(',');
    buf.write(whole[i]);
  }
  return buf.toString();
}