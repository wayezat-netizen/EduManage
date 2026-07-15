<<<<<<< HEAD
/// Admin dashboard — school-wide KPIs (students, staff, attendance, fees)
/// plus visual stats, quick actions, trends, top performers, today's
/// events, and a recent-activity feed. Rebuilt to match the "EduSmart"
/// light/purple reference design pixel-for-pixel (layout, colors,
/// alignment) while keeping every element interactive.
///
/// Reads [AdminDashboardSummary] via the controller; renders loading /
/// error / data states (screen DoD).
///
/// NOTE 1: Quick Action routes below (`_Routes.*`) are placeholders matching
/// common go_router naming conventions used elsewhere in this app. Swap them
/// for your real Add Student / Add Teacher / Notice Board route paths.
///
/// NOTE 2: `_mockWeeklyAttendance`, `_mockMonthlyFees`, `_mockClassSlices`,
/// `_mockTopPerformers`, `_mockTodaysEvents`, `_mockRecentActivity` and
/// `_noticeBannerText` are placeholder in-memory data (Phase 1 mock-data
/// pattern used elsewhere in the app). Swap each card's data source for a
/// real provider/entity once the backend exposes it — every card is wired
/// to read live [AdminDashboardSummary] fields wherever that data already
/// exists (totals, attendance %, fees collected/outstanding, collection
/// rate, overdue challans).
///
/// NOTE 3: Charts are hand-drawn with CustomPainter — no chart package
/// dependency added, so this drops in without touching pubspec.yaml.
=======
/// Admin dashboard — school-wide KPIs (students, staff, fees, attendance), a
/// fee-collection trend chart, a fee-status donut, the most recent admissions,
/// and a cross-module activity feed. Reads [AdminDashboardSummary] via the
/// controller; renders loading / error / data states (screen DoD).
>>>>>>> 8d02001200e32e12f66bb2a3881cebed5d41aee7
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
<<<<<<< HEAD
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/error/failure.dart';
=======

import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
>>>>>>> 8d02001200e32e12f66bb2a3881cebed5d41aee7
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../students/domain/entities/registration.dart';
import '../../domain/entities/admin_dashboard_summary.dart';
import '../../domain/entities/fee_status_breakdown.dart';
import '../../domain/entities/monthly_fee_point.dart';
import '../controllers/admin_dashboard_controller.dart';
import '../controllers/dashboard_providers.dart';

<<<<<<< HEAD
// ---------------------------------------------------------------------------
// LIGHT / PURPLE PALETTE — matches the reference image exactly. Kept local
// (not routed through AppTokens/AppThemes) so this screen always renders
// the same regardless of the app's active theme. If/when "Sapphire
// Executive" (or another palette) is confirmed as the app-wide theme, these
// can be promoted into AppTokens and swapped for `t.xxx` lookups.
// ---------------------------------------------------------------------------
class _L {
  static const bg = Color(0xFFF6F7FB);
  static const card = Colors.white;
  static const border = Color(0xFFEBEDF5);
  static const text = Color(0xFF1B2036);
  static const textMuted = Color(0xFF8D93A8);
  static const purple = Color(0xFF6D5CFB);
  static const purpleDeep = Color(0xFF5A46F0);
  static const purpleTint = Color(0xFFF1EEFF);
  static const blue = Color(0xFF3B82F6);
  static const blueTint = Color(0xFFE9F1FE);
  static const green = Color(0xFF20C285);
  static const greenTint = Color(0xFFE4F9F1);
  static const orange = Color(0xFFF6A93B);
  static const orangeTint = Color(0xFFFFF3E1);
  static const red = Color(0xFFEF5A6F);
  static const redTint = Color(0xFFFDEAEC);
  static const indigo = Color(0xFF6366F1);
  static const gold = Color(0xFFF5B942);
  static const silver = Color(0xFFB5BAC9);
  static const bronze = Color(0xFFD08A5C);
}

class _Routes {
  static const addStudent = '/admin/students/new';
  static const addTeacher = '/admin/staff/new';
  static const takeAttendance = '/admin/attendance';
  static const collectFees = '/admin/fees/collect';
  static const noticeBoard = '/admin/notices';
  static const calendar = '/admin/calendar';
  static const activityLog = '/admin/activity';
  static const studentsList = '/admin/students';
  static const feeReport = '/admin/fees/report';
  static const resultsReport = '/admin/exams/results';
  static const settings = '/admin/settings';
  static const profile = '/admin/profile';
}

// ---------------------------------------------------------------------------
// MOCK DATA — replace with real providers/entities when ready.
// ---------------------------------------------------------------------------

const _noticeBannerText = 'School will remain closed on 20 Jul on account of Muharram.';

/// Mon → Sun attendance % — drives the "Attendance Overview" bar chart.
const _mockWeeklyAttendance = [92.0, 87.0, 94.0, 89.0, 91.0, 79.0, 4.0];
const _weekLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Cumulative fees collected across the month — drives "Fees Collection".
const _mockMonthlyFees = [7800.0, 9600.0, 12400.0, 11800.0, 14200.0, 16500.0, 15800.0, 18300.0, 20200.0];
const _monthLabels = ['1 Jul', '5 Jul', '10 Jul', '15 Jul', '20 Jul', '25 Jul', '31 Jul'];

class _ClassSlice {
  const _ClassSlice(this.label, this.count, this.color);
  final String label;
  final int count;
  final Color color;
}

const _mockClassSlices = [
  _ClassSlice('Class 10', 6, _L.blue),
  _ClassSlice('Class 9', 5, _L.purple),
  _ClassSlice('Class 8', 4, _L.green),
  _ClassSlice('Class 7', 3, _L.orange),
];

class _TopPerformer {
  const _TopPerformer(this.name, this.pct, this.rankColor);
  final String name;
  final int pct;
  final Color rankColor;
}

const _mockTopPerformers = [
  _TopPerformer('Ayesha Ali', 95, _L.gold),
  _TopPerformer('Ali Raza', 92, _L.silver),
  _TopPerformer('Hassan Khan', 89, _L.bronze),
];

class _EventItem {
  const _EventItem(this.time, this.title, this.location, this.color);
  final String time;
  final String title;
  final String location;
  final Color color;
}

const _mockTodaysEvents = [
  _EventItem('09:00 AM', 'Class 10 – Mathematics', 'Room 101', _L.blue),
  _EventItem('11:00 AM', 'Staff Meeting', 'Conference Room', _L.green),
  _EventItem('02:00 PM', 'Science Lab Session', 'Lab 2', _L.orange),
];

class _ActivityItem {
  const _ActivityItem(this.icon, this.color, this.title, this.time, {this.amount});
  final IconData icon;
  final Color color;
  final String title;
  final String time;
  final String? amount;
}

const _mockRecentActivity = [
  _ActivityItem(Icons.payments_rounded, _L.green, 'Ali Raza paid fee', '10:30 AM', amount: 'Rs 2,500'),
  _ActivityItem(Icons.event_available_rounded, _L.blue, 'Ayesha Ali attendance marked', '09:15 AM'),
  _ActivityItem(Icons.person_add_rounded, _L.purple, 'New teacher John Smith added', 'Yesterday'),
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
    final user = ref.watch(authControllerProvider).valueOrNull;
    final summary = ref.watch(adminDashboardControllerProvider);

    return Scaffold(
      backgroundColor: _L.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _EntranceFade(child: _buildHeader(context, user)),
            const SizedBox(height: 20),
            summary.when(
              loading: () => const Padding(
                padding: EdgeInsets.only(top: 120),
                child: Center(child: CircularProgressIndicator(color: _L.purple)),
              ),
              error: (error, _) => EmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Could not load the dashboard',
                message: error is Failure ? error.message : error.toString(),
                action: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: _L.purple),
                  onPressed: () => ref.invalidate(adminDashboardControllerProvider),
                  child: const Text('Retry'),
                ),
              ),
              data: (s) => _DashboardLayout(summary: s, notificationsBell: null),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, user) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '${_greeting()}, ',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: _L.text),
                  ),
                  Text(
                    '${user?.fullName ?? 'Ayesha Khan'}!',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: _L.purple),
                  ),
                  const SizedBox(width: 8),
                  const Text('👋', style: TextStyle(fontSize: 22)),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                "Here's what's happening in your school today.",
                style: TextStyle(color: _L.textMuted, fontSize: 14),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        _NoticeBanner(text: _noticeBannerText, onViewNotice: () => context.push(_Routes.noticeBoard)),
        const SizedBox(width: 16),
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

/// Top app bar row: search field, notification bell (with dropdown), and
/// avatar + name/role + chevron (with a small profile/settings/logout
/// dropdown menu). Rendered above the greeting row in `_DashboardTopBar`
/// so it can be reused if this page is later dropped inside a shell that
/// doesn't already provide one.
class DashboardTopBar extends StatefulWidget {
  const DashboardTopBar({super.key, this.userName = 'Ayesha Khan', this.userRole = 'Admin'});

  final String userName;
  final String userRole;

  @override
  State<DashboardTopBar> createState() => _DashboardTopBarState();
}

class _DashboardTopBarState extends State<DashboardTopBar> {
  bool _notificationsOpen = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _L.card,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: Row(
        children: [
          const Expanded(child: _SearchBar()),
          const SizedBox(width: 20),
          _ThemeToggleButton(),
          const SizedBox(width: 12),
          _NotificationBell(
            open: _notificationsOpen,
            onToggle: () => setState(() => _notificationsOpen = !_notificationsOpen),
          ),
          const SizedBox(width: 16),
          _AvatarMenu(name: widget.userName, role: widget.userRole),
        ],
      ),
    );
  }
}

/// Small sun/theme icon button that sits to the left of the notification
/// bell in the reference header. Currently a no-op visual affordance —
/// wire it to your ThemeMode provider when a dark theme is added.
class _ThemeToggleButton extends StatelessWidget {
  const _ThemeToggleButton();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _L.bg,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {},
        child: const Padding(
          padding: EdgeInsets.all(10),
          child: Icon(Icons.wb_sunny_outlined, color: _L.text, size: 20),
        ),
      ),
    );
  }
}

/// Fades + gently slides its child up on first build.
class _EntranceFade extends StatefulWidget {
  const _EntranceFade({required this.child, this.delay = Duration.zero, this.duration = const Duration(milliseconds: 450)});
  final Widget child;
  final Duration delay;
  final Duration duration;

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
        offset: _visible ? Offset.zero : const Offset(0, 0.12),
        duration: widget.duration,
        curve: Curves.easeOutCubic,
        child: widget.child,
=======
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
>>>>>>> 8d02001200e32e12f66bb2a3881cebed5d41aee7
      ),
      data: (s) => _AdminDashboardView(summary: s, adminName: user?.fullName ?? 'Admin'),
    );
  }
}

<<<<<<< HEAD
/// Amber notice/announcement banner shown next to the greeting.
class _NoticeBanner extends StatefulWidget {
  const _NoticeBanner({required this.text, required this.onViewNotice});
  final String text;
  final VoidCallback onViewNotice;

  @override
  State<_NoticeBanner> createState() => _NoticeBannerState();
}

class _NoticeBannerState extends State<_NoticeBanner> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: _L.bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _hovering ? _L.orange.withValues(alpha: 0.4) : _L.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(color: _L.orangeTint, shape: BoxShape.circle),
              child: const Icon(Icons.campaign_rounded, color: _L.orange, size: 18),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(widget.text, style: const TextStyle(color: _L.text, fontSize: 12.5, height: 1.3)),
            ),
            const SizedBox(width: 10),
            InkWell(
              onTap: widget.onViewNotice,
              child: const Text(
                'View Notice',
                style: TextStyle(color: _L.purple, fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Search field that grows a purple glow border on focus.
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
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      constraints: const BoxConstraints(maxWidth: 420),
      height: 42,
      decoration: BoxDecoration(
        color: _L.bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _focused ? _L.purple.withValues(alpha: 0.6) : _L.border, width: 1.4),
        boxShadow: _focused ? [BoxShadow(color: _L.purple.withValues(alpha: 0.15), blurRadius: 14, spreadRadius: 1)] : [],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: _focused ? _L.purple : _L.textMuted, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              focusNode: _focusNode,
              style: const TextStyle(color: _L.text, fontSize: 13.5),
              decoration: InputDecoration(
                hintText: 'Search anything... (Ctrl+/)',
                hintStyle: TextStyle(color: _L.textMuted.withValues(alpha: 0.8), fontSize: 13.5),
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
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: _L.bg,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.notifications_none_rounded, color: _L.text, size: 22),
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(color: _L.red, shape: BoxShape.circle),
                      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                      child: Text('${_mockRecentActivity.length}',
                          style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 50,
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
                    color: _L.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _L.border),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 24, offset: const Offset(0, 12))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        child: Text('Notifications', style: TextStyle(color: _L.text, fontWeight: FontWeight.w700, fontSize: 13)),
                      ),
                      const Divider(height: 12, color: _L.border),
                      ..._mockRecentActivity.map(
                        (a) => ListTile(
                          dense: true,
                          leading: Icon(a.icon, color: a.color, size: 20),
                          title: Text(a.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _L.text, fontSize: 12.5)),
                          subtitle: Text(a.time, style: const TextStyle(color: _L.textMuted, fontSize: 11)),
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

/// Avatar + name/role + chevron with a small dropdown (Profile / Settings /
/// Logout) — matches the top-right identity chip in the reference image.
class _AvatarMenu extends StatelessWidget {
  const _AvatarMenu({required this.name, required this.role});
  final String name;
  final String role;

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'A';
    return PopupMenuButton<String>(
      offset: const Offset(0, 46),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: _L.border)),
      color: _L.card,
      onSelected: (value) {
        switch (value) {
          case 'profile':
            context.push(_Routes.profile);
            break;
          case 'settings':
            context.push(_Routes.settings);
            break;
          case 'logout':
            break;
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem(value: 'profile', child: Text('Profile', style: TextStyle(color: _L.text))),
        PopupMenuItem(value: 'settings', child: Text('Settings', style: TextStyle(color: _L.text))),
        PopupMenuDivider(),
        PopupMenuItem(value: 'logout', child: Text('Logout', style: TextStyle(color: _L.red))),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: _L.purple,
            child: Text(initial, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(color: _L.text, fontWeight: FontWeight.w700, fontSize: 13)),
              Text(role, style: const TextStyle(color: _L.textMuted, fontSize: 11)),
            ],
          ),
          const SizedBox(width: 6),
          const Icon(Icons.keyboard_arrow_down_rounded, color: _L.textMuted, size: 18),
        ],
      ),
    );
  }
}

/// Small date/time chip that ticks over on its own.
class _LiveDateChip extends StatefulWidget {
  const _LiveDateChip();

  @override
  State<_LiveDateChip> createState() => _LiveDateChipState();
}

class _LiveDateChipState extends State<_LiveDateChip> {
  late DateTime _now = DateTime.now();
  late final Timer _timer;

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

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

  @override
  Widget build(BuildContext context) {
    final wd = _weekdays[_now.weekday - 1];
    final mo = _months[_now.month - 1];
    final h12 = _now.hour % 12 == 0 ? 12 : _now.hour % 12;
    final min = _now.minute.toString().padLeft(2, '0');
    final ampm = _now.hour >= 12 ? 'PM' : 'AM';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _L.bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _L.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.calendar_today_rounded, size: 15, color: _L.purple),
          const SizedBox(width: 8),
          Text('$wd, ${_now.day} $mo', style: const TextStyle(color: _L.text, fontWeight: FontWeight.w700, fontSize: 12.5)),
          const SizedBox(width: 6),
          Text('·', style: TextStyle(color: _L.textMuted)),
          const SizedBox(width: 6),
          Text('$h12:$min $ampm', style: const TextStyle(color: _L.text, fontWeight: FontWeight.w700, fontSize: 12.5)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// MAIN LAYOUT — two columns: wide content column (left) + narrow panel
// (right: Quick Actions / Today's Events / Recent Activities), stacked on
// narrow screens.
// ---------------------------------------------------------------------------
=======
class _AdminDashboardView extends ConsumerWidget {
  const _AdminDashboardView({required this.summary, required this.adminName});
>>>>>>> 8d02001200e32e12f66bb2a3881cebed5d41aee7

class _DashboardLayout extends StatefulWidget {
  const _DashboardLayout({required this.summary, this.notificationsBell});
  final AdminDashboardSummary summary;
<<<<<<< HEAD
  final Widget? notificationsBell;
=======
  final String adminName;
>>>>>>> 8d02001200e32e12f66bb2a3881cebed5d41aee7

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final admissions = ref.watch(recentAdmissionsProvider);

<<<<<<< HEAD
class _DashboardLayoutState extends State<_DashboardLayout> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _timeRange = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Animation<double> _fade(double startFraction) =>
      CurvedAnimation(parent: _controller, curve: Interval(startFraction, 1.0, curve: Curves.easeOut));

  Widget _staggered({required int index, required Widget child}) {
    final fade = _fade(index * 0.07);
    return AnimatedBuilder(
      animation: fade,
      child: child,
      builder: (context, kid) => Opacity(
        opacity: fade.value,
        child: Transform.translate(offset: Offset(0, (1 - fade.value) * 16), child: kid),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth >= 1200;
    final summary = widget.summary;

    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _staggered(index: 0, child: _TimeRangeSelector(selected: _timeRange, onChanged: (i) => setState(() => _timeRange = i))),
        const SizedBox(height: 16),
        _staggered(index: 1, child: _buildStatCardsRow(summary)),
        const SizedBox(height: 20),
        _staggered(
          index: 2,
          child: LayoutBuilder(
            builder: (context, c) {
              final stacked = c.maxWidth < 720;
              final bar = _AttendanceBarChartCard();
              final line = _FeesLineChartCard(summary: summary);
              return stacked
                  ? Column(children: [bar, const SizedBox(height: 20), line])
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [Expanded(child: bar), const SizedBox(width: 20), Expanded(child: line)],
                    );
            },
          ),
        ),
        const SizedBox(height: 20),
        _staggered(
          index: 3,
          child: LayoutBuilder(
            builder: (context, c) {
              final stacked = c.maxWidth < 900;
              final classCard = _ClassDistributionCard(summary: summary);
              final feeCard = _FeeStatusCard(summary: summary);
              final topCard = const _TopPerformersCard();
              return stacked
                  ? Column(children: [classCard, const SizedBox(height: 20), feeCard, const SizedBox(height: 20), topCard])
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: classCard),
                        const SizedBox(width: 20),
                        Expanded(child: feeCard),
                        const SizedBox(width: 20),
                        Expanded(child: topCard),
                      ],
                    );
            },
          ),
        ),
      ],
    );

    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _staggered(index: 1, child: const _QuickActionsPanel()),
        const SizedBox(height: 20),
        _staggered(index: 2, child: const _TodaysEventsCard()),
        const SizedBox(height: 20),
        _staggered(index: 3, child: const _RecentActivitiesCard()),
      ],
    );

    return isWide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 7, child: left),
              const SizedBox(width: 20),
              SizedBox(width: 340, child: right),
            ],
          )
        : Column(children: [left, const SizedBox(height: 20), right]);
  }

  Widget _buildStatCardsRow(AdminDashboardSummary summary) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = constraints.maxWidth < 640 ? 1 : (constraints.maxWidth < 980 ? 2 : 4);
        double widthFor() =>
            count == 4 ? (constraints.maxWidth - 16 * 3) / 4 : (count == 2 ? (constraints.maxWidth - 16) / 2 : constraints.maxWidth);

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _StatCard(
              label: 'Total Students',
              value: summary.totalStudents.toDouble(),
              formatter: (v) => _intComma(v.round()),
              growthText: '↑ 12 this month',
              growthColor: _L.green,
              icon: Icons.people_alt_rounded,
              tint: _L.blue,
              tintBg: _L.blueTint,
              sparkline: const [40.0, 44, 42, 48, 50, 47, 53],
              onTap: () => context.push(_Routes.studentsList),
              width: widthFor(),
            ),
            _StatCard(
              label: 'Total Teachers',
              value: summary.totalTeachers.toDouble(),
              formatter: (v) => _intComma(v.round()),
              growthText: '↑ 5 this month',
              growthColor: _L.green,
              icon: Icons.co_present_rounded,
              tint: _L.green,
              tintBg: _L.greenTint,
              sparkline: const [20.0, 22, 21, 24, 23, 25, 27],
              onTap: () => context.push(_Routes.addTeacher),
              width: widthFor(),
            ),
            _StatCard(
              label: 'Attendance Today',
              value: summary.attendanceTodayPct * 100,
              formatter: (v) => '${v.round()}%',
              growthText: '↑ 4% from yesterday',
              growthColor: _L.green,
              icon: Icons.event_available_rounded,
              tint: _L.purple,
              tintBg: _L.purpleTint,
              sparkline: _mockWeeklyAttendance,
              onTap: () => context.push(_Routes.takeAttendance),
              width: widthFor(),
            ),
            _StatCard(
              label: 'Fees Collected',
              value: summary.feesCollected,
              formatter: _pkr,
              growthText: '↓ 8% from last month',
              growthColor: _L.red,
              icon: Icons.account_balance_wallet_rounded,
              tint: _L.orange,
              tintBg: _L.orangeTint,
              sparkline: _mockMonthlyFees,
              onTap: () => context.push(_Routes.collectFees),
              width: widthFor(),
            ),
          ],
        );
      },
=======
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
>>>>>>> 8d02001200e32e12f66bb2a3881cebed5d41aee7
    );
  }
}

<<<<<<< HEAD
/// Base light card — white bg, soft border, subtle shadow, gentle hover
/// lift. Used by every panel to match the reference image's card style.
class _Card extends StatefulWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(20), this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  State<_Card> createState() => _CardState();
}

class _CardState extends State<_Card> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      cursor: widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, _hovering ? -3 : 0, 0),
          padding: widget.padding,
          decoration: BoxDecoration(
            color: _L.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _hovering ? _L.purple.withValues(alpha: 0.25) : _L.border),
            boxShadow: [
              BoxShadow(
                color: _hovering ? _L.purple.withValues(alpha: 0.12) : Colors.black.withValues(alpha: 0.03),
                blurRadius: _hovering ? 22 : 12,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Pill-style Today / This Week / This Month selector with animated
/// sliding highlight.
class _TimeRangeSelector extends StatelessWidget {
  const _TimeRangeSelector({required this.selected, required this.onChanged});
  final int selected;
  final ValueChanged<int> onChanged;
  static const _labels = ['Today', 'This Week', 'This Month'];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _L.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _L.border),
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? _L.purple : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                boxShadow: isSelected ? [BoxShadow(color: _L.purple.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))] : [],
              ),
              child: Text(
                _labels[i],
                style: TextStyle(color: isSelected ? Colors.white : _L.textMuted, fontWeight: FontWeight.w600, fontSize: 12.5),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// KPI card: icon chip, count-up value, growth badge, and a soft sparkline
/// underneath — matches the reference cards. Tappable (navigates to the
/// relevant module) and lifts/glows on hover. Border is permanently tinted
/// to the card's accent color (per the reference design) and deepens
/// further on hover.
class _StatCard extends StatefulWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.formatter,
    required this.growthText,
    required this.growthColor,
    required this.icon,
    required this.tint,
    required this.tintBg,
    required this.sparkline,
    required this.width,
    this.onTap,
  });

  final String label;
  final double value;
  final String Function(double) formatter;
  final String growthText;
  final Color growthColor;
  final IconData icon;
  final Color tint;
  final Color tintBg;
  final List<double> sparkline;
  final double width;
  final VoidCallback? onTap;

  @override
  State<_StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<_StatCard> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, _hovering ? -4 : 0, 0),
          width: widget.width,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          decoration: BoxDecoration(
            color: _L.card,
            borderRadius: BorderRadius.circular(16),
            // Always-on tinted border (matches reference), deepens on hover.
            border: Border.all(color: widget.tint.withValues(alpha: _hovering ? 0.45 : 0.22), width: _hovering ? 1.4 : 1.2),
            boxShadow: [
              BoxShadow(
                color: _hovering ? widget.tint.withValues(alpha: 0.18) : widget.tint.withValues(alpha: 0.06),
                blurRadius: _hovering ? 22 : 12,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(color: widget.tintBg, borderRadius: BorderRadius.circular(12)),
                    child: Icon(widget.icon, color: widget.tint, size: 22),
                  ),
                  const Spacer(),
                  Icon(Icons.arrow_forward_rounded, color: _hovering ? widget.tint : _L.textMuted.withValues(alpha: 0.5), size: 18),
                ],
              ),
              const SizedBox(height: 14),
              Text(widget.label, style: const TextStyle(color: _L.textMuted, fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              _CountUp(
                value: widget.value,
                formatter: widget.formatter,
                style: const TextStyle(color: _L.text, fontSize: 24, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: widget.growthColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                child: Text(widget.growthText, style: TextStyle(color: widget.growthColor, fontSize: 10.5, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 40,
                width: double.infinity,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 1000),
                  curve: Curves.easeOutCubic,
                  builder: (context, progress, _) => CustomPaint(
                    size: Size.infinite,
                    painter: _SparklinePainter(values: widget.sparkline, progress: progress, color: widget.tint),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Simple wavy sparkline used inside each KPI card.
class _SparklinePainter extends CustomPainter {
  _SparklinePainter({required this.values, required this.progress, required this.color});
  final List<double> values;
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final maxV = values.reduce(math.max);
    final minV = values.reduce(math.min);
    final range = (maxV - minV).abs() < 1e-6 ? 1 : (maxV - minV);
    final step = size.width / (values.length - 1);

    Offset pointAt(int i) {
      final normalized = (values[i] - minV) / range;
      final y = size.height - normalized * size.height;
      return Offset(step * i, y);
    }

    final path = Path()..moveTo(pointAt(0).dx, pointAt(0).dy);
    for (var i = 1; i < values.length; i++) {
      final p0 = pointAt(i - 1);
      final p1 = pointAt(i);
      final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
      if (i == values.length - 1) path.lineTo(p1.dx, p1.dy);
    }

    final metrics = path.computeMetrics().toList();
    final drawPath = Path();
    for (final m in metrics) {
      drawPath.addPath(m.extractPath(0, m.length * progress), Offset.zero);
    }

    canvas.drawPath(
      drawPath,
      Paint()
        ..color = color.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) => oldDelegate.progress != progress || oldDelegate.values != values;
}

/// Counts a number up from 0 to [value] and hands the animated value to
/// [formatter] on every frame.
class _CountUp extends StatelessWidget {
  const _CountUp({required this.value, required this.formatter, required this.style, this.duration = const Duration(milliseconds: 900)});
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

// ---------------------------------------------------------------------------
// ATTENDANCE OVERVIEW — bar chart with hover tooltip + period dropdown.
// ---------------------------------------------------------------------------

class _AttendanceBarChartCard extends StatefulWidget {
  @override
  State<_AttendanceBarChartCard> createState() => _AttendanceBarChartCardState();
}

class _AttendanceBarChartCardState extends State<_AttendanceBarChartCard> {
  int? _hoverIndex;
  String _period = 'This Week';

  @override
  Widget build(BuildContext context) {
    return _Card(
=======
class _FeeCollectionCard extends StatelessWidget {
  const _FeeCollectionCard({required this.series});

  final List<MonthlyFeePoint> series;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
>>>>>>> 8d02001200e32e12f66bb2a3881cebed5d41aee7
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
<<<<<<< HEAD
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.bar_chart_rounded, color: _L.purple, size: 18),
                  SizedBox(width: 8),
                  Text('Attendance Overview', style: TextStyle(color: _L.text, fontSize: 15, fontWeight: FontWeight.w700)),
                ],
              ),
              _PeriodDropdown(value: _period, options: const ['This Week', 'Last Week'], onChanged: (v) => setState(() => _period = v)),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            width: double.infinity,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, progress, _) => LayoutBuilder(
                builder: (context, constraints) => MouseRegion(
                  onHover: (e) => _updateHover(e.localPosition, constraints.maxWidth),
                  onExit: (_) => setState(() => _hoverIndex = null),
                  child: CustomPaint(
                    size: Size(constraints.maxWidth, constraints.maxHeight),
                    painter: _BarChartPainter(
                      values: _mockWeeklyAttendance,
                      progress: progress,
                      barColor: _L.purple,
                      hoverIndex: _hoverIndex,
                      gridColor: _L.border,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(children: _weekLabels.map((d) => Expanded(child: Text(d, textAlign: TextAlign.center, style: const TextStyle(color: _L.textMuted, fontSize: 11)))).toList()),
=======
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
>>>>>>> 8d02001200e32e12f66bb2a3881cebed5d41aee7
        ],
      ),
    );
  }
}

<<<<<<< HEAD
  void _updateHover(Offset localPosition, double width) {
    final count = _mockWeeklyAttendance.length;
    if (width <= 0) return;
    final step = width / count;
    final index = (localPosition.dx / step).floor().clamp(0, count - 1);
    if (index != _hoverIndex) setState(() => _hoverIndex = index);
  }
}

class _BarChartPainter extends CustomPainter {
  _BarChartPainter({required this.values, required this.progress, required this.barColor, required this.gridColor, this.hoverIndex});
  final List<double> values;
  final double progress;
  final Color barColor;
  final Color gridColor;
  final int? hoverIndex;

  @override
  void paint(Canvas canvas, Size size) {
    const topPad = 30.0, bottomPad = 4.0;
    final chartH = size.height - topPad - bottomPad;
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = topPad + chartH * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final count = values.length;
    final slot = size.width / count;
    final barWidth = slot * 0.42;

    for (var i = 0; i < count; i++) {
      final isHover = hoverIndex == i;
      final h = (values[i].clamp(0, 100) / 100) * chartH * progress;
      final x = slot * i + (slot - barWidth) / 2;
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(x, size.height - bottomPad - h, barWidth, h),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      );
      canvas.drawRRect(
        rect,
        Paint()..color = isHover ? barColor : barColor.withValues(alpha: 0.55),
      );

      if (isHover) {
        final label = '${values[i].round()}%';
        final tp = TextPainter(
          text: TextSpan(text: label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
          textDirection: TextDirection.ltr,
        )..layout();
        final bubbleW = tp.width + 12;
        final bubbleY = size.height - bottomPad - h - tp.height - 14;
        var bubbleX = x + barWidth / 2 - bubbleW / 2;
        bubbleX = bubbleX.clamp(0, size.width - bubbleW);
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(bubbleX, math.max(bubbleY, 0), bubbleW, tp.height + 8), const Radius.circular(6)),
          Paint()..color = barColor,
        );
        tp.paint(canvas, Offset(bubbleX + 6, math.max(bubbleY, 0) + 4));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.hoverIndex != hoverIndex || oldDelegate.values != values;
}

// ---------------------------------------------------------------------------
// FEES COLLECTION — area/line chart with hover tooltip + period dropdown.
// ---------------------------------------------------------------------------

class _FeesLineChartCard extends StatefulWidget {
  const _FeesLineChartCard({required this.summary});
  final AdminDashboardSummary summary;

  @override
  State<_FeesLineChartCard> createState() => _FeesLineChartCardState();
}

class _FeesLineChartCardState extends State<_FeesLineChartCard> {
  int? _hoverIndex;
  String _period = 'This Month';

  @override
  Widget build(BuildContext context) {
    final values = List<double>.from(_mockMonthlyFees);
    values[values.length - 1] = widget.summary.feesCollected == 0 ? values.last : widget.summary.feesCollected;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.show_chart_rounded, color: _L.orange, size: 18),
                  SizedBox(width: 8),
                  Text('Fees Collection', style: TextStyle(color: _L.text, fontSize: 15, fontWeight: FontWeight.w700)),
                ],
              ),
              _PeriodDropdown(value: _period, options: const ['This Month', 'Last Month'], onChanged: (v) => setState(() => _period = v)),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            width: double.infinity,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 1100),
              curve: Curves.easeOutCubic,
              builder: (context, progress, _) => LayoutBuilder(
                builder: (context, constraints) => MouseRegion(
                  onHover: (e) => _updateHover(e.localPosition, constraints.maxWidth, values.length),
                  onExit: (_) => setState(() => _hoverIndex = null),
                  child: CustomPaint(
                    size: Size(constraints.maxWidth, constraints.maxHeight),
                    painter: _LineChartPainter(
                      values: values,
                      progress: progress,
                      lineColor: _L.orange,
                      fillColors: [_L.orange.withValues(alpha: 0.22), _L.orange.withValues(alpha: 0.0)],
                      hoverIndex: _hoverIndex,
                      gridColor: _L.border,
                      valueFormatter: _pkr,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(children: _monthLabels.map((d) => Expanded(child: Text(d, textAlign: TextAlign.center, style: const TextStyle(color: _L.textMuted, fontSize: 10.5)))).toList()),
        ],
      ),
    );
  }

  void _updateHover(Offset localPosition, double width, int count) {
    if (count < 2 || width <= 0) return;
    final step = width / (count - 1);
    final index = (localPosition.dx / step).round().clamp(0, count - 1);
    if (index != _hoverIndex) setState(() => _hoverIndex = index);
  }
}

class _LineChartPainter extends CustomPainter {
  _LineChartPainter({
    required this.values,
    required this.progress,
    required this.lineColor,
    required this.fillColors,
    required this.gridColor,
    required this.valueFormatter,
    this.hoverIndex,
  });

  final List<double> values;
  final double progress;
  final Color lineColor;
  final List<Color> fillColors;
  final Color gridColor;
  final String Function(double) valueFormatter;
  final int? hoverIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final maxV = values.reduce(math.max);
    final minV = 0.0;
    final range = (maxV - minV).abs() < 1e-6 ? 1 : (maxV - minV);
    const topPad = 16.0, bottomPad = 4.0;
    final chartH = size.height - topPad - bottomPad;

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

    final metrics = fullPath.computeMetrics().toList();
    final drawPath = Path();
    for (final m in metrics) {
      drawPath.addPath(m.extractPath(0, m.length * progress), Offset.zero);
    }

    final fillPath = Path.from(drawPath)
      ..lineTo(step * (count - 1) * progress, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fillPath,
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: fillColors).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    canvas.drawPath(
      drawPath,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final visibleCount = (count * progress).ceil().clamp(0, count);
    for (var i = 0; i < visibleCount; i++) {
      final isHover = hoverIndex == i;
      if (!isHover && i != count - 1) continue;
      final p = pointAt(i);
      canvas.drawCircle(p, isHover ? 5.5 : 3.5, Paint()..color = Colors.white);
      canvas.drawCircle(p, isHover ? 5.5 : 3.5, Paint()..color = lineColor..style = PaintingStyle.stroke..strokeWidth = isHover ? 2.5 : 2);
    }

    if (hoverIndex != null && hoverIndex! < count) {
      final p = pointAt(hoverIndex!);
      final label = valueFormatter(values[hoverIndex!]);
      final tp = TextPainter(
        text: TextSpan(text: label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
        textDirection: TextDirection.ltr,
      )..layout();
      final bubbleW = tp.width + 12;
      final bubbleH = tp.height + 8;
      var bubbleX = p.dx - bubbleW / 2;
      bubbleX = bubbleX.clamp(0, size.width - bubbleW);
      final bubbleY = (p.dy - bubbleH - 10).clamp(0, size.height - bubbleH);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(bubbleX, bubbleY.toDouble(), bubbleW, bubbleH), const Radius.circular(6)),
        Paint()..color = lineColor,
      );
      tp.paint(canvas, Offset(bubbleX + 6, bubbleY.toDouble() + 4));
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.hoverIndex != hoverIndex || oldDelegate.values != values;
}

/// Small "This Week / This Month" style dropdown used on chart cards.
class _PeriodDropdown extends StatelessWidget {
  const _PeriodDropdown({required this.value, required this.options, required this.onChanged});
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      initialValue: value,
      onSelected: onChanged,
      offset: const Offset(0, 34),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: _L.border)),
      color: _L.card,
      itemBuilder: (context) => options.map((o) => PopupMenuItem(value: o, child: Text(o, style: const TextStyle(color: _L.text, fontSize: 13)))).toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: _L.bg, borderRadius: BorderRadius.circular(8), border: Border.all(color: _L.border)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value, style: const TextStyle(color: _L.text, fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: _L.textMuted),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// STUDENTS BY CLASS — donut + legend.
// ---------------------------------------------------------------------------

class _ClassDistributionCard extends StatelessWidget {
  const _ClassDistributionCard({required this.summary});
  final AdminDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final total = summary.totalStudents > 0 ? summary.totalStudents : _mockClassSlices.fold<int>(0, (s, c) => s + c.count);

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Students by Class', style: TextStyle(color: _L.text, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          Row(
            children: [
              _MiniDonut(
                slices: _mockClassSlices.map((c) => c.count.toDouble()).toList(),
                colors: _mockClassSlices.map((c) => c.color).toList(),
                size: 108,
                thickness: 16,
                centerLabel: '$total',
                centerSubLabel: 'Total',
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  children: _mockClassSlices
                      .map(
                        (c) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              Container(width: 8, height: 8, decoration: BoxDecoration(color: c.color, shape: BoxShape.circle)),
                              const SizedBox(width: 8),
                              Expanded(child: Text(c.label, style: const TextStyle(color: _L.text, fontSize: 12.5))),
                              Text('${c.count} (${(c.count / total * 100).round()}%)', style: const TextStyle(color: _L.textMuted, fontSize: 11.5, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _ViewAllButton(label: 'View All Students', onTap: () => context.push(_Routes.studentsList)),
        ],
      ),
    );
  }
}

/// Multi-slice donut chart (used for class distribution) — animates its
/// sweep in on first build.
class _MiniDonut extends StatelessWidget {
  const _MiniDonut({required this.slices, required this.colors, this.size = 120, this.thickness = 14, this.centerLabel, this.centerSubLabel});
  final List<double> slices;
  final List<Color> colors;
  final double size;
  final double thickness/// Admin dashboard — school-wide KPIs (students, staff, fees, attendance), a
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

class _DashboardLayout extends StatefulWidget {
  const _DashboardLayout({required this.summary, this.notificationsBell});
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
};
  final String? centerLabel;
  final String? centerSubLabel;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) => SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(size: Size(size, size), painter: _MultiDonutPainter(slices: slices, colors: colors, thickness: thickness, progress: progress)),
            if (centerLabel != null)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(centerLabel!, style: const TextStyle(color: _L.text, fontSize: 18, fontWeight: FontWeight.w800)),
                  if (centerSubLabel != null) Text(centerSubLabel!, style: const TextStyle(color: _L.textMuted, fontSize: 10.5)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _MultiDonutPainter extends CustomPainter {
  _MultiDonutPainter({required this.slices, required this.colors, required this.thickness, required this.progress});
  final List<double> slices;
  final List<Color> colors;
  final double thickness;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<double>(0, (s, v) => s + v);
    if (total <= 0) return;
    final rect = Rect.fromLTWH(0, 0, size.width, size.height).deflate(thickness / 2);
    var startAngle = -math.pi / 2;
    for (var i = 0; i < slices.length; i++) {
      final sweep = (slices[i] / total) * 2 * math.pi * progress;
      final paint = Paint()
        ..color = colors[i % colors.length]
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += (slices[i] / total) * 2 * math.pi;
    }
  }

  @override
  bool shouldRepaint(covariant _MultiDonutPainter oldDelegate) => oldDelegate.progress != progress || oldDelegate.slices != slices;
}

// ---------------------------------------------------------------------------
// FEE COLLECTION STATUS — single-ring donut with collected/pending.
// ---------------------------------------------------------------------------

class _FeeStatusCard extends StatelessWidget {
  const _FeeStatusCard({required this.summary});
  final AdminDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Fee Collection Status', style: TextStyle(color: _L.text, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          Center(
            child: _SingleRingDonut(
              progress: summary.collectionRate,
              size: 128,
              thickness: 16,
              trackColor: _L.border,
              progressColor: _L.green,
              centerLabel: '${(summary.collectionRate * 100).round()}%',
              centerSubLabel: 'Collected',
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _FeeStatusMetric(label: 'Collected', value: _pkr(summary.feesCollected), color: _L.green),
              _FeeStatusMetric(label: 'Pending', value: _pkr(summary.feesOutstanding), color: _L.red),
            ],
          ),
          const SizedBox(height: 16),
          _ViewAllButton(label: 'View Fee Report', onTap: () => context.push(_Routes.feeReport)),
        ],
      ),
    );
  }
}

class _FeeStatusMetric extends StatelessWidget {
  const _FeeStatusMetric({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: _L.textMuted, fontSize: 11.5)),
        const SizedBox(height: 3),
        Text(value, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _SingleRingDonut extends StatelessWidget {
  const _SingleRingDonut({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    this.size = 120,
    this.thickness = 14,
    this.centerLabel,
    this.centerSubLabel,
  });
  final double progress;
  final Color trackColor;
  final Color progressColor;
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
            CustomPaint(size: Size(size, size), painter: _DonutPainter(progress: animated, trackColor: trackColor, progressColor: progressColor, thickness: thickness)),
            if (centerLabel != null)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(centerLabel!, style: const TextStyle(color: _L.text, fontSize: 22, fontWeight: FontWeight.w800)),
                  if (centerSubLabel != null) Text(centerSubLabel!, style: const TextStyle(color: _L.textMuted, fontSize: 11.5)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.progress, required this.trackColor, required this.progressColor, required this.thickness});
  final double progress;
  final Color trackColor;
  final Color progressColor;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height).deflate(thickness / 2);
    canvas.drawArc(rect, 0, 2 * math.pi, false, Paint()..color = trackColor..style = PaintingStyle.stroke..strokeWidth = thickness);
    final sweep = 2 * math.pi * progress;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.max(sweep, 0.001),
      false,
      Paint()
        ..color = progressColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) => oldDelegate.progress != progress;
}

// ---------------------------------------------------------------------------
// TOP PERFORMERS
// ---------------------------------------------------------------------------

class _TopPerformersCard extends StatefulWidget {
  const _TopPerformersCard();

  @override
  State<_TopPerformersCard> createState() => _TopPerformersCardState();
}

class _TopPerformersCardState extends State<_TopPerformersCard> {
  String _period = 'This Month';

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.emoji_events_rounded, color: _L.gold, size: 18),
                  SizedBox(width: 8),
                  Text('Top Performers', style: TextStyle(color: _L.text, fontSize: 15, fontWeight: FontWeight.w700)),
                ],
              ),
              _PeriodDropdown(value: _period, options: const ['This Month', 'This Term'], onChanged: (v) => setState(() => _period = v)),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < _mockTopPerformers.length; i++) _PerformerRow(rank: i + 1, performer: _mockTopPerformers[i]),
          const SizedBox(height: 4),
          _ViewAllButton(label: 'View All Results', onTap: () => context.push(_Routes.resultsReport)),
        ],
      ),
    );
  }
}

class _PerformerRow extends StatefulWidget {
  const _PerformerRow({required this.rank, required this.performer});
  final int rank;
  final _TopPerformer performer;

  @override
  State<_PerformerRow> createState() => _PerformerRowState();
}

class _PerformerRowState extends State<_PerformerRow> {
  bool _hovering = false;

  static const _medalIcons = [Icons.looks_one_rounded, Icons.looks_two_rounded, Icons.looks_3_rounded];

  @override
  Widget build(BuildContext context) {
    final p = widget.performer;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        margin: const EdgeInsets.only(bottom: 2),
        decoration: BoxDecoration(color: _hovering ? _L.bg : null, borderRadius: BorderRadius.circular(10)),
        child: Row(
          children: [
            Icon(_medalIcons[(widget.rank - 1).clamp(0, 2)], color: p.rankColor, size: 20),
            const SizedBox(width: 10),
            CircleAvatar(radius: 15, backgroundColor: p.rankColor.withValues(alpha: 0.15), child: Text(p.name[0], style: TextStyle(color: p.rankColor, fontWeight: FontWeight.w700, fontSize: 12))),
            const SizedBox(width: 10),
            Expanded(child: Text(p.name, style: const TextStyle(color: _L.text, fontSize: 13, fontWeight: FontWeight.w600))),
            Text('${p.pct}%', style: const TextStyle(color: _L.green, fontSize: 13, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

/// Outlined "View all" style link button used at the bottom of cards.
class _ViewAllButton extends StatefulWidget {
  const _ViewAllButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  State<_ViewAllButton> createState() => _ViewAllButtonState();
}

class _ViewAllButtonState extends State<_ViewAllButton> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _hovering ? _L.purpleTint : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _hovering ? _L.purple.withValues(alpha: 0.4) : _L.border),
          ),
          child: Text(widget.label, style: const TextStyle(color: _L.purple, fontSize: 12.5, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// RIGHT PANEL — Quick Actions / Today's Events / Recent Activities.
// ---------------------------------------------------------------------------

class _QuickActionsPanel extends StatelessWidget {
  const _QuickActionsPanel();

  static const _actions = [
    (Icons.person_add_rounded, 'Add Student', _L.blue, _L.blueTint, _Routes.addStudent),
    (Icons.person_add_alt_1_rounded, 'Add Teacher', _L.green, _L.greenTint, _Routes.addTeacher),
    (Icons.event_note_rounded, 'Mark Attendance', _L.purple, _L.purpleTint, _Routes.takeAttendance),
    (Icons.payment_rounded, 'Collect Fees', _L.orange, _L.orangeTint, _Routes.collectFees),
  ];

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Quick Actions', style: TextStyle(color: _L.text, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.4,
            children: _actions.map((a) => _QuickActionTile(icon: a.$1, label: a.$2, color: a.$3, colorBg: a.$4, route: a.$5)).toList(),
=======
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
>>>>>>> 8d02001200e32e12f66bb2a3881cebed5d41aee7
          ),
        ],
      ),
    );
  }
}

<<<<<<< HEAD
class _QuickActionTile extends StatefulWidget {
  const _QuickActionTile({required this.icon, required this.label, required this.color, required this.colorBg, required this.route});
  final IconData icon;
  final String label;
  final Color color;
  final Color colorBg;
  final String route;

  @override
  State<_QuickActionTile> createState() => _QuickActionTileState();
}

class _QuickActionTileState extends State<_QuickActionTile> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => context.push(widget.route),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: widget.colorBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _hovering ? widget.color.withValues(alpha: 0.5) : Colors.transparent, width: 1.4),
          ),
          child: Row(
            children: [
              Icon(widget.icon, color: widget.color, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(widget.label, style: TextStyle(color: widget.color, fontSize: 11.5, fontWeight: FontWeight.w700), maxLines: 2)),
              Icon(Icons.chevron_right_rounded, color: widget.color.withValues(alpha: 0.7), size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodaysEventsCard extends StatelessWidget {
  const _TodaysEventsCard();

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Today's Events", style: TextStyle(color: _L.text, fontSize: 15, fontWeight: FontWeight.w700)),
              GestureDetector(
                onTap: () => context.push(_Routes.calendar),
                child: const Text('View Calendar', style: TextStyle(color: _L.purple, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < _mockTodaysEvents.length; i++)
            _EventRow(event: _mockTodaysEvents[i], showDivider: i != _mockTodaysEvents.length - 1),
        ],
      ),
    );
  }
}

class _EventRow extends StatefulWidget {
  const _EventRow({required this.event, required this.showDivider});
  final _EventItem event;
  final bool showDivider;

  @override
  State<_EventRow> createState() => _EventRowState();
}

class _EventRowState extends State<_EventRow> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        decoration: BoxDecoration(
          color: _hovering ? _L.bg : null,
          borderRadius: BorderRadius.circular(8),
          border: widget.showDivider ? const Border(bottom: BorderSide(color: _L.border)) : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(width: 8, height: 8, margin: const EdgeInsets.only(top: 4), decoration: BoxDecoration(color: e.color, shape: BoxShape.circle)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.time, style: TextStyle(color: e.color, fontSize: 11, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(e.title, style: const TextStyle(color: _L.text, fontSize: 12.5, fontWeight: FontWeight.w600)),
                  Text(e.location, style: const TextStyle(color: _L.textMuted, fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentActivitiesCard extends StatelessWidget {
  const _RecentActivitiesCard();

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Recent Activities', style: TextStyle(color: _L.text, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          for (final a in _mockRecentActivity) _ActivityRow(activity: a),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: () => context.push(_Routes.activityLog),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Text('View All Activities', style: TextStyle(color: _L.purple, fontSize: 12, fontWeight: FontWeight.w700)),
                SizedBox(width: 4),
                Icon(Icons.arrow_forward_rounded, color: _L.purple, size: 14),
              ],
            ),
          ),
        ],
      ),
=======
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
>>>>>>> 8d02001200e32e12f66bb2a3881cebed5d41aee7
    );
  }
}

<<<<<<< HEAD
class _ActivityRow extends StatefulWidget {
  const _ActivityRow({required this.activity});
  final _ActivityItem activity;

  @override
  State<_ActivityRow> createState() => _ActivityRowState();
}

class _ActivityRowState extends State<_ActivityRow> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(color: _hovering ? _L.bg : null, borderRadius: BorderRadius.circular(8)),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(color: a.color.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(a.icon, color: a.color, size: 15),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.title, style: const TextStyle(color: _L.text, fontSize: 12.5, fontWeight: FontWeight.w600)),
                  Text(a.time, style: const TextStyle(color: _L.textMuted, fontSize: 11)),
                ],
              ),
            ),
            if (a.amount != null)
              Text(a.amount!, style: const TextStyle(color: _L.green, fontSize: 12, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// FORMATTERS
// ---------------------------------------------------------------------------

String _pkr(double amount) => 'Rs ${_intComma(amount.round())}';

String _intComma(int n) {
  final whole = n.toString();
=======
String? _pctDelta(double? v) => v == null ? null : '${v >= 0 ? '+' : ''}${v.toStringAsFixed(1)}%';

String? _signedInt(int? v) => v == null ? null : '${v >= 0 ? '+' : ''}$v';

/// Compact PKR formatting with thousands separators (e.g. `Rs 27,000`).
String _pkr(double amount) {
  final whole = amount.round().toString();
>>>>>>> 8d02001200e32e12f66bb2a3881cebed5d41aee7
  final buf = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) buf.write(',');
    buf.write(whole[i]);
  }
  return 'Rs $buf';
}
