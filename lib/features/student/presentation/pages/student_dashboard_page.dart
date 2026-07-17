/// Student dashboard — headline KPIs (Attendance · Fees Due · Notices · Classes
/// Today) + the next class. Read-only. Renders loading / error / data states.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/student_dashboard_summary.dart';
import '../controllers/student_providers.dart';

class StudentDashboardPage extends ConsumerWidget {
  const StudentDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final summary = ref.watch(studentDashboardControllerProvider);

    return summary.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Padding(
        padding: const EdgeInsets.all(24),
        child: EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load your dashboard',
          message: error is Failure ? error.message : error.toString(),
          action: FilledButton(
            onPressed: () => ref.invalidate(studentDashboardControllerProvider),
            child: const Text('Retry'),
          ),
        ),
      ),
      data: (s) =>
          _SummaryView(summary: s, studentName: user?.fullName ?? 'Student'),
    );
  }
}

class _SummaryView extends StatelessWidget {
  const _SummaryView({required this.summary, required this.studentName});

  final StudentDashboardSummary summary;
  final String studentName;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return DashboardShell(
      greeting: 'Hello, $studentName',
      subtitle: 'Here is your day at a glance.',
      kpis: [
        StatCard(
          label: 'My Attendance',
          value: '${(summary.attendancePct * 100).round()}%',
          icon: Icons.event_available_rounded,
          tint: t.green,
        ),
        StatCard(
          label: 'Fees Due',
          value: summary.hasDues ? 'Rs ${summary.feesDue.round()}' : 'Cleared',
          icon: Icons.payments_rounded,
          tint: summary.hasDues ? t.red : t.green,
        ),
        StatCard(
          label: 'Unread Notices',
          value: summary.unreadNotices.toString(),
          icon: Icons.campaign_rounded,
          tint: t.royal,
        ),
        StatCard(
          label: 'Classes Today',
          value: summary.classesToday.toString(),
          icon: Icons.schedule_rounded,
          tint: t.royal,
        ),
      ],
      tableCard: summary.nextClass == null
          ? null
          : _NextClassCard(nextClass: summary.nextClass!),
    );
  }
}

class _NextClassCard extends StatelessWidget {
  const _NextClassCard({required this.nextClass});

  final String nextClass;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: t.royal.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(t.radiusSm),
            ),
            child: Icon(Icons.play_circle_rounded, color: t.royal),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Next class', style: TextStyle(color: t.gray, fontSize: 12)),
              Text(
                nextClass,
                style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
