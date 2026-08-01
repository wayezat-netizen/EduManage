import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../student/presentation/controllers/student_providers.dart';
import '../controllers/attendance_summary_providers.dart';

final _dayFmt = DateFormat('EEE, d MMM');

class StudentAttendancePage extends ConsumerStatefulWidget {
  const StudentAttendancePage({super.key});

  @override
  ConsumerState<StudentAttendancePage> createState() =>
      _StudentAttendancePageState();
}

class _StudentAttendancePageState extends ConsumerState<StudentAttendancePage> {
  AttendanceRange _range = AttendanceRange.week;

  @override
  Widget build(BuildContext context) {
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
        final eligAsync = ref.watch(
          studentAttendanceEligibilityProvider((
            studentId: studentId,
            classId: classId,
          )),
        );
        final daysAsync = ref.watch(
          studentAttendanceProvider((
            studentId: studentId,
            classId: classId,
            range: _range,
          )),
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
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
                          'My Attendance',
                          style: TextStyle(
                            color: t.text,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_range.label}, for '
                          '${student?.className ?? "your class"}.',
                          style: TextStyle(color: t.gray),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  _RangeToggle(
                    value: _range,
                    onChanged: (r) => setState(() => _range = r),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              eligAsync.when(
                loading: () => const SizedBox.shrink(),
                // Say that eligibility could not be worked out rather than
                // rendering nothing — a silently absent banner is
                // indistinguishable from "you are eligible".
                error: (_, _) => AlertBanner(
                  title: 'Eligibility unavailable',
                  message:
                      "We couldn't check your exam eligibility just now. "
                      'Your attendance below is still accurate.',
                  icon: Icons.info_outline_rounded,
                ),
                data: (e) => _EligibilityBanner(eligibility: e),
              ),
              const SizedBox(height: 20),
              daysAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => EmptyState(icon: Icons.error_outline_rounded, title: 'Could not load attendance', message: '$e'),
                data: (days) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _RangeSummary(days: days, range: _range),
                    const SizedBox(height: 16),
                    AppCard(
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
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Week / Month segmented switch.
class _RangeToggle extends StatelessWidget {
  const _RangeToggle({required this.value, required this.onChanged});

  final AttendanceRange value;
  final ValueChanged<AttendanceRange> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: t.bg2,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: t.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final r in AttendanceRange.values)
            GestureDetector(
              onTap: () => onChanged(r),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: r == value ? t.royal : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  r == AttendanceRange.week ? 'Week' : 'Month',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: r == value ? Colors.white : t.gray,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Counts for whatever range is showing, so the list has a headline rather
/// than leaving the student to tally rows themselves.
class _RangeSummary extends StatelessWidget {
  const _RangeSummary({required this.days, required this.range});

  final List<DayAttendance> days;
  final AttendanceRange range;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    var present = 0, absent = 0, late = 0, leave = 0, unmarked = 0;
    for (final d in days) {
      switch (d.status) {
        case 'present':
          present++;
        case 'absent':
          absent++;
        case 'late':
          late++;
        case 'leave':
          leave++;
        default:
          unmarked++;
      }
    }
    final marked = days.length - unmarked;
    final pct = marked == 0 ? 0.0 : (present + late) / marked * 100;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${pct.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  marked == 0
                      ? 'Nothing marked ${range.label.toLowerCase()}'
                      : 'across $marked marked ${marked == 1 ? "day" : "days"}',
                  style: TextStyle(fontSize: 12, color: t.gray),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Tally(label: 'Present', count: present, color: t.green),
              _Tally(label: 'Late', count: late, color: t.royal),
              _Tally(label: 'Leave', count: leave, color: t.amber),
              _Tally(label: 'Absent', count: absent, color: t.red),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tally extends StatelessWidget {
  const _Tally({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(label, style: TextStyle(fontSize: 10.5, color: t.gray)),
        ],
      ),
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