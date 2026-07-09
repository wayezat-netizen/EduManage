/// Teacher dashboard — headline KPIs (Classes · Students · Today's Attendance ·
/// Pending Marks) plus a "My Classes" list. Reads [TeacherDashboardSummary] via
/// the controller; renders loading / error / data states (screen DoD).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../attendance/domain/entities/class_info.dart';
import '../../domain/entities/teacher_dashboard_summary.dart';
import '../controllers/teacher_dashboard_controller.dart';

class TeacherDashboardPage extends ConsumerWidget {
  const TeacherDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final summary = ref.watch(teacherDashboardControllerProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'My Dashboard',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: t.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Your classes and what needs attention today.',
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
                    ref.invalidate(teacherDashboardControllerProvider),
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

  final TeacherDashboardSummary summary;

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
                label: 'My Classes',
                value: summary.classesCount.toString(),
                icon: Icons.class_rounded,
                tint: t.royal,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'My Students',
                value: summary.studentsCount.toString(),
                icon: Icons.people_rounded,
                tint: t.royal,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: "Today's Attendance",
                value: '${(summary.todayAttendancePct * 100).round()}%',
                icon: Icons.event_available_rounded,
                tint: t.green,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Pending Marks',
                value: summary.pendingMarks.toString(),
                icon: Icons.assignment_rounded,
                tint: t.amber,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Pending Homework',
                value: summary.pendingHomework.toString(),
                icon: Icons.assignment_turned_in_rounded,
                tint: t.amber,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          'My Classes',
          style: TextStyle(
            color: t.text,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        if (summary.classes.isEmpty)
          const EmptyState(
            icon: Icons.class_outlined,
            title: 'No classes assigned',
          )
        else
          Column(
            children: [
              for (final c in summary.classes) _ClassRow(info: c),
            ],
          ),
      ],
    );
  }
}

class _ClassRow extends StatelessWidget {
  const _ClassRow({required this.info});

  final ClassInfo info;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: t.royal.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(t.radiusSm),
              ),
              child: Icon(Icons.class_rounded, color: t.royal, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                info.name,
                style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              '${info.studentCount} students',
              style: TextStyle(color: t.gray, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
