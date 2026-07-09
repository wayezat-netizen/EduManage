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
    final t = Theme.of(context).extension<AppTokens>()!;
    final user = ref.watch(authControllerProvider).valueOrNull;
    final summary = ref.watch(studentDashboardControllerProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hello, ${user?.fullName ?? 'Student'}',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: t.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Here is your day at a glance.',
            style: TextStyle(color: t.gray),
          ),
          const SizedBox(height: 24),
          summary.when(
            loading: () => const Padding(
              padding: EdgeInsets.only(top: 64),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load your dashboard',
              message: error is Failure ? error.message : error.toString(),
              action: FilledButton(
                onPressed: () =>
                    ref.invalidate(studentDashboardControllerProvider),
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

  final StudentDashboardSummary summary;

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
                label: 'My Attendance',
                value: '${(summary.attendancePct * 100).round()}%',
                icon: Icons.event_available_rounded,
                tint: t.green,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Fees Due',
                value: summary.hasDues
                    ? 'Rs ${summary.feesDue.round()}'
                    : 'Cleared',
                icon: Icons.payments_rounded,
                tint: summary.hasDues ? t.red : t.green,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Unread Notices',
                value: summary.unreadNotices.toString(),
                icon: Icons.campaign_rounded,
                tint: t.royal,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Classes Today',
                value: summary.classesToday.toString(),
                icon: Icons.schedule_rounded,
                tint: t.royal,
              ),
            ),
          ],
        ),
        if (summary.nextClass != null) ...[
          const SizedBox(height: 24),
          AppCard(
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
                      summary.nextClass!,
                      style: TextStyle(
                        color: t.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
