import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

/// Role-aware dashboard. For the skeleton it shows placeholder KPI tiles; the
/// team swaps in real, role-specific charts and data (plan §7).
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final user = ref.watch(authControllerProvider).valueOrNull;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome back, ${user?.fullName ?? ''}',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: t.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Here is what is happening at your school today.',
            style: TextStyle(color: t.gray),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: const [
              SizedBox(
                width: 240,
                child: StatCard(
                  label: 'Total Students',
                  value: '—',
                  icon: Icons.people_rounded,
                ),
              ),
              SizedBox(
                width: 240,
                child: StatCard(
                  label: 'Attendance Today',
                  value: '—',
                  icon: Icons.event_available_rounded,
                ),
              ),
              SizedBox(
                width: 240,
                child: StatCard(
                  label: 'Fees Collected',
                  value: '—',
                  icon: Icons.payments_rounded,
                ),
              ),
              SizedBox(
                width: 240,
                child: StatCard(
                  label: 'Active Notices',
                  value: '—',
                  icon: Icons.campaign_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
