import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../student/presentation/controllers/student_providers.dart';
import '../controllers/attendance_summary_providers.dart';

final _dayFmt = DateFormat('EEE, d MMM');

class StudentAttendancePage extends ConsumerWidget {
  const StudentAttendancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final studentAsync = ref.watch(currentStudentProvider);

    return studentAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(24),
        child: EmptyState(icon: Icons.error_outline_rounded, title: 'Could not load your record', message: '$e'),
      ),
      data: (student) {
        final classId = student?.classId;
        if (classId == null) {
          return const Padding(padding: EdgeInsets.all(24), child: EmptyState(icon: Icons.class_outlined, title: 'No class assigned'));
        }
        final studentId = ref.watch(currentStudentIdProvider);
        final args = (studentId: studentId, classId: classId);
        final weekAsync = ref.watch(studentWeeklyAttendanceProvider(args));
        final eligAsync = ref.watch(studentAttendanceEligibilityProvider(args));

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('My Attendance', style: TextStyle(color: t.text, fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('This week, for ${student?.className ?? "your class"}.', style: TextStyle(color: t.gray)),
              const SizedBox(height: 20),
              eligAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
                data: (e) => _EligibilityBanner(eligibility: e),
              ),
              const SizedBox(height: 20),
              weekAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => EmptyState(icon: Icons.error_outline_rounded, title: 'Could not load attendance', message: '$e'),
                data: (days) => AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < days.length; i++) ...[
                        if (i > 0) Divider(height: 1, color: t.border),
                        _DayRow(day: days[i]),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EligibilityBanner extends StatelessWidget {
  const _EligibilityBanner({required this.eligibility});
  final AttendanceEligibility eligibility;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final ok = eligibility.isEligible;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ok ? t.greenLt : t.redLt,
        borderRadius: BorderRadius.circular(t.radius),
        border: Border.all(color: (ok ? t.green : t.red).withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(ok ? Icons.check_circle_rounded : Icons.warning_rounded, color: ok ? t.green : t.red),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${eligibility.percentage.toStringAsFixed(1)}% attendance',
                    style: TextStyle(fontWeight: FontWeight.w700, color: ok ? t.green : t.red)),
                const SizedBox(height: 2),
                Text(
                  ok
                      ? 'You meet the 75% minimum required to sit in the exam hall.'
                      : 'Below the 75% minimum — you are not allowed to sit in the exam hall until attendance improves.',
                  style: TextStyle(fontSize: 12.5, color: t.text),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.day});
  final DayAttendance day;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final tone = switch (day.status) {
      'present' => BadgeTone.success,
      'absent' => BadgeTone.danger,
      'late' => BadgeTone.info,
      'leave' => BadgeTone.warning,
      _ => BadgeTone.neutral,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          Expanded(child: Text(_dayFmt.format(day.date), style: TextStyle(color: t.text, fontWeight: FontWeight.w600))),
          StatusBadge(day.status == '—' ? 'No record' : day.status, tone: tone),
        ],
      ),
    );
  }
}