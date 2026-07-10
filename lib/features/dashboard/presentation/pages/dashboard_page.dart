/// Admin dashboard — school-wide KPIs (students, staff, attendance, fees,
/// admissions, notices) plus a fee-collection panel and a recent-notices panel.
/// Reads [AdminDashboardSummary] via the controller; renders loading / error /
/// data states (screen DoD).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/stat_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../notices/domain/entities/notice.dart';
import '../../domain/entities/admin_dashboard_summary.dart';
import '../controllers/admin_dashboard_controller.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final user = ref.watch(authControllerProvider).valueOrNull;
    final summary = ref.watch(adminDashboardControllerProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome back, ${user?.fullName ?? 'Admin'}',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: t.text,
            ),
          ),
          const SizedBox(height: 4),
          Text('Here is what is happening at your school today.',
              style: TextStyle(color: t.gray)),
          const SizedBox(height: 24),
          summary.when(
            loading: () => const Padding(
              padding: EdgeInsets.only(top: 64),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load the dashboard',
              message: error is Failure ? error.message : error.toString(),
              action: FilledButton(
                onPressed: () =>
                    ref.invalidate(adminDashboardControllerProvider),
                child: const Text('Retry'),
              ),
            ),
            data: (s) => _SummaryView(summary: s),
          ),
        ],
      ),
    );
  }
}

class _SummaryView extends StatelessWidget {
  const _SummaryView({required this.summary});

  final AdminDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Total Students',
                value: summary.totalStudents.toString(),
                icon: Icons.people_rounded,
                tint: t.royal,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Total Staff',
                value: summary.totalStaff.toString(),
                icon: Icons.badge_rounded,
                tint: t.royal,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Teachers',
                value: summary.totalTeachers.toString(),
                icon: Icons.co_present_rounded,
                tint: t.royal,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Attendance Today',
                value: '${(summary.attendanceTodayPct * 100).round()}%',
                icon: Icons.event_available_rounded,
                tint: t.green,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Fees Collected',
                value: _pkr(summary.feesCollected),
                icon: Icons.payments_rounded,
                tint: t.green,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Outstanding Fees',
                value: _pkr(summary.feesOutstanding),
                icon: Icons.account_balance_wallet_rounded,
                tint: summary.feesOutstanding > 0 ? t.red : t.green,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Pending Admissions',
                value: summary.pendingAdmissions.toString(),
                icon: Icons.how_to_reg_rounded,
                tint: t.amber,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Active Notices',
                value: summary.activeNotices.toString(),
                icon: Icons.campaign_rounded,
                tint: t.royal,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 720;
            final fee = _FeeCollectionPanel(summary: summary);
            final notices = _RecentNoticesPanel(notices: summary.recentNotices);
            if (!wide) {
              return Column(
                children: [fee, const SizedBox(height: 16), notices],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: fee),
                const SizedBox(width: 16),
                Expanded(child: notices),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _FeeCollectionPanel extends StatelessWidget {
  const _FeeCollectionPanel({required this.summary});

  final AdminDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Fee Collection',
            style: TextStyle(
              color: t.text,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${(summary.collectionRate * 100).round()}% of billed fees collected',
            style: TextStyle(color: t.gray, fontSize: 13),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: summary.collectionRate,
              minHeight: 10,
              backgroundColor: t.bg2,
              valueColor: AlwaysStoppedAnimation(t.green),
            ),
          ),
          const SizedBox(height: 20),
          _FeeRow(label: 'Collected', value: _pkr(summary.feesCollected), color: t.green),
          const SizedBox(height: 10),
          _FeeRow(label: 'Outstanding', value: _pkr(summary.feesOutstanding), color: t.red),
          const SizedBox(height: 10),
          _FeeRow(
            label: 'Overdue challans',
            value: summary.overdueChallans.toString(),
            color: t.amber,
          ),
        ],
      ),
    );
  }
}

class _FeeRow extends StatelessWidget {
  const _FeeRow({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: TextStyle(color: t.gray, fontSize: 13))),
        Text(
          value,
          style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _RecentNoticesPanel extends StatelessWidget {
  const _RecentNoticesPanel({required this.notices});

  final List<Notice> notices;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Notices',
            style: TextStyle(
              color: t.text,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          if (notices.isEmpty)
            Text('No notices yet.', style: TextStyle(color: t.gray))
          else
            for (var i = 0; i < notices.length; i++) ...[
              if (i > 0) const Divider(height: 18),
              _NoticeRow(notice: notices[i]),
            ],
        ],
      ),
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({required this.notice});

  final Notice notice;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          notice.pinned ? Icons.push_pin_rounded : Icons.campaign_outlined,
          size: 18,
          color: notice.pinned ? t.amber : t.gray,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                notice.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(
                _relativeDate(notice.publishedAt),
                style: TextStyle(color: t.gray, fontSize: 12),
              ),
            ],
          ),
        ),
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

String _relativeDate(DateTime d) {
  final days = DateTime.now().difference(d).inDays;
  if (days <= 0) return 'Today';
  if (days == 1) return 'Yesterday';
  return '$days days ago';
}