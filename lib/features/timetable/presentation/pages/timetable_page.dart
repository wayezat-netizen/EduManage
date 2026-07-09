/// Shared Timetable screen — built once, rendered for every role (build_plan §3).
/// Groups the selected class's slots by weekday. Loading / empty / error states.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/timetable_slot.dart';
import '../controllers/timetable_providers.dart';

const _weekdayNames = {
  1: 'Monday',
  2: 'Tuesday',
  3: 'Wednesday',
  4: 'Thursday',
  5: 'Friday',
  6: 'Saturday',
  7: 'Sunday',
};

class TimetablePage extends ConsumerWidget {
  const TimetablePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final slots = ref.watch(timetableControllerProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Timetable',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: t.text,
            ),
          ),
          const SizedBox(height: 4),
          Text('Your weekly class schedule.', style: TextStyle(color: t.gray)),
          const SizedBox(height: 24),
          slots.when(
            loading: () => const Padding(
              padding: EdgeInsets.only(top: 64),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load the timetable',
              message: error is Failure ? error.message : error.toString(),
              action: FilledButton(
                onPressed: () => ref.invalidate(timetableControllerProvider),
                child: const Text('Retry'),
              ),
            ),
            data: (list) => list.isEmpty
                ? const EmptyState(
                    icon: Icons.schedule_rounded,
                    title: 'No timetable yet',
                  )
                : _WeekView(slots: list),
          ),
        ],
      ),
    );
  }
}

class _WeekView extends StatelessWidget {
  const _WeekView({required this.slots});

  final List<TimetableSlot> slots;

  @override
  Widget build(BuildContext context) {
    final byDay = <int, List<TimetableSlot>>{};
    for (final s in slots) {
      (byDay[s.weekday] ??= []).add(s);
    }
    final days = byDay.keys.toList()..sort();
    for (final d in days) {
      byDay[d]!.sort((a, b) => a.startTime.compareTo(b.startTime));
    }

    return Column(
      children: [
        for (final day in days) _DayCard(day: day, slots: byDay[day]!),
      ],
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.day, required this.slots});

  final int day;
  final List<TimetableSlot> slots;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _weekdayNames[day] ?? 'Day $day',
              style: TextStyle(
                color: t.text,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < slots.length; i++) ...[
              if (i > 0) Divider(height: 16, color: t.border),
              _SlotRow(slot: slots[i]),
            ],
          ],
        ),
      ),
    );
  }
}

class _SlotRow extends StatelessWidget {
  const _SlotRow({required this.slot});

  final TimetableSlot slot;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(
            '${slot.startTime} – ${slot.endTime}',
            style: TextStyle(color: t.gray, fontSize: 13),
          ),
        ),
        Expanded(
          child: Text(
            slot.subjectName,
            style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
          ),
        ),
        Text(slot.teacherName, style: TextStyle(color: t.gray, fontSize: 13)),
      ],
    );
  }
}
