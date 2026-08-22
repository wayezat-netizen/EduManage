/// Shared Timetable screen — built once, rendered for every role.
/// Displays a weekly grid of days/periods or a vertical list for today.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/timetable_slot.dart';
import '../controllers/timetable_providers.dart';
import '../../../attendance/presentation/controllers/attendance_providers.dart'
    show teacherClassesProvider;

const _weekdayNames = {
  1: 'Mon',
  2: 'Tue',
  3: 'Wed',
  4: 'Thu',
  5: 'Fri',
};

const _periodLabels = [
  ('P1', '8:00–8:45'),
  ('P2', '8:50–9:35'),
  ('P3', '9:40–10:25'),
  ('P4', '11:00–11:45'),
  ('P5', '11:50–12:35'),
  ('P6', '1:30–2:15'),
];

class TimetablePage extends ConsumerStatefulWidget {
  const TimetablePage({super.key});

  @override
  ConsumerState<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends ConsumerState<TimetablePage> {
  bool _isWeeklyGrid = true;
  int _selectedDay = DateTime.now().weekday.clamp(1, 5);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final slotsAsync = ref.watch(timetableControllerProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stacks on a phone — as a plain Row the title column plus the
          // fixed-width toggle overflowed by 138px at 420px wide.
          LayoutBuilder(
            builder: (context, constraints) {
              final titleBlock = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Timetable',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: t.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Your weekly class schedule.',
                    style: TextStyle(color: t.gray, fontSize: 13.5),
                  ),
                ],
              );
              // View toggle buttons: Weekly Grid / Day View.
              //
              // [stretch] is used when the toggle sits on its own line: as two
              // intrinsically-sized buttons the pair is wider than a 360px
              // phone and the second one was clipped, so there the buttons
              // share the full width instead.
              Widget buildToggle({required bool stretch}) => Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: t.bg2,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: t.border),
                ),
                child: Row(
                  mainAxisSize: stretch ? MainAxisSize.max : MainAxisSize.min,
                  children: [
                    for (final (label, active, onPressed) in <(
                      String,
                      bool,
                      VoidCallback,
                    )>[
                      (
                        'Weekly Grid',
                        _isWeeklyGrid,
                        () => setState(() => _isWeeklyGrid = true),
                      ),
                      (
                        'Day View',
                        !_isWeeklyGrid,
                        () => setState(() => _isWeeklyGrid = false),
                      ),
                    ]) ...[
                      if (label == 'Day View') const SizedBox(width: 4),
                      if (stretch)
                        Expanded(
                          child: _ToggleButton(
                            label: label,
                            active: active,
                            onPressed: onPressed,
                          ),
                        )
                      else
                        _ToggleButton(
                          label: label,
                          active: active,
                          onPressed: onPressed,
                        ),
                    ],
                  ],
                ),
              );

              if (constraints.maxWidth < 620) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    titleBlock,
                    const SizedBox(height: 14),
                    buildToggle(stretch: true),
                  ],
                );
              }
              final toggle = buildToggle(stretch: false);
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: titleBlock),
                  const SizedBox(width: 16),
                  toggle,
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          slotsAsync.when(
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
            data: (list) {
              if (list.isEmpty) {
                return const EmptyState(
                  icon: Icons.schedule_rounded,
                  title: 'No timetable yet',
                  message: 'Ask admin to assign subjects and classes.',
                );
              }
              return _isWeeklyGrid
                  ? _WeeklyGridView(slots: list)
                  : _DayVerticalView(
                      slots: list,
                      selectedDay: _selectedDay,
                      onDaySelected: (day) => setState(() => _selectedDay = day),
                    );
            },
          ),
        ],
      ),
    );
  }
}

class _ToggleButton extends StatelessWidget {
  const _ToggleButton({
    required this.label,
    required this.active,
    required this.onPressed,
  });

  final String label;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return SizedBox(
      height: 32,
      child: TextButton(
        style: TextButton.styleFrom(
          backgroundColor: active ? t.royal : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        onPressed: onPressed,
        child: Text(
          label,
          maxLines: 1,
          // Ellipsizes rather than painting past the pill when the pair is
          // sharing a narrow phone's width.
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: active ? Colors.white : t.text,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _WeeklyGridView extends StatelessWidget {
  const _WeeklyGridView({required this.slots});

  final List<TimetableSlot> slots;

  int _periodIndexForSlot(TimetableSlot slot) {
    final start = slot.startTime.replaceAll(':', '');
    if (start.startsWith('0800') || start.startsWith('800')) return 0;
    if (start.startsWith('0850') || start.startsWith('850')) return 1;
    if (start.startsWith('0940') || start.startsWith('940')) return 2;
    if (start.startsWith('1100')) return 3;
    if (start.startsWith('1150')) return 4;
    if (start.startsWith('1330') || start.startsWith('0130') || start.startsWith('130')) return 5;
    return -1;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final todayWeekday = DateTime.now().weekday;

    final grid = <int, Map<int, TimetableSlot>>{
      for (int i = 1; i <= 5; i++) i: <int, TimetableSlot>{},
    };

    for (final s in slots) {
      if (s.weekday >= 1 && s.weekday <= 5) {
        final periodIdx = _periodIndexForSlot(s);
        if (periodIdx != -1) {
          grid[s.weekday]![periodIdx] = s;
        }
      }
    }

    // The grid needs this much room before its cells stop being readable:
    // the period column plus five day columns. Below it the whole table
    // scrolls sideways instead of squeezing Friday and the "Today" badge off
    // the right edge, which is what a 360–430px phone used to do.
    const periodColumnWidth = 110.0;
    const minDayColumnWidth = 130.0;
    const minGridWidth = periodColumnWidth + minDayColumnWidth * 5;

    final table = Table(
        columnWidths: const {
          0: FixedColumnWidth(periodColumnWidth),
          1: FlexColumnWidth(),
          2: FlexColumnWidth(),
          3: FlexColumnWidth(),
          4: FlexColumnWidth(),
          5: FlexColumnWidth(),
        },
        border: TableBorder(
          horizontalInside: BorderSide(color: t.border2, width: 1),
          verticalInside: BorderSide(color: t.border2, width: 1),
        ),
        children: [
          // Header Row
          TableRow(
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(t.radius),
                topRight: Radius.circular(t.radius),
              ),
            ),
            children: [
              _buildHeaderCell(context, 'Period', isPeriodColumn: true),
              for (int day = 1; day <= 5; day++)
                _buildHeaderCell(
                  context,
                  _weekdayNames[day]!,
                  isToday: day == todayWeekday,
                ),
            ],
          ),
          // Period Rows
          for (int pIdx = 0; pIdx < _periodLabels.length; pIdx++)
            TableRow(
              children: [
                // Period Details Column
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _periodLabels[pIdx].$1,
                        style: TextStyle(
                          color: t.text,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _periodLabels[pIdx].$2,
                        style: TextStyle(
                          color: t.gray,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                // Days Columns
                for (int day = 1; day <= 5; day++)
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: _SlotCard(slot: grid[day]![pIdx]),
                  ),
              ],
            ),
        ],
      );

    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(t.radius),
        border: Border.all(color: t.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Wide enough for the real grid: render it as before, letting the
          // day columns flex to fill the card.
          if (constraints.maxWidth >= minGridWidth) return table;
          // Otherwise give it its minimum and let the reader scroll to Friday,
          // rather than clipping the last column and the bottom rows.
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            child: SizedBox(width: minGridWidth, child: table),
          );
        },
      ),
    );
  }

  Widget _buildHeaderCell(
    BuildContext context,
    String label, {
    bool isPeriodColumn = false,
    bool isToday = false,
  }) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: isToday ? t.royal : t.text,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
            if (isToday) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: t.royal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Today',
                  style: TextStyle(
                    color: t.royal,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SlotCard extends ConsumerWidget {
  const _SlotCard({this.slot});

  final TimetableSlot? slot;

  (Color, Color) _colorsForSubject(BuildContext context, String subject) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final s = subject.toLowerCase();
    if (s.contains('math')) return (t.royal, t.royal.withValues(alpha: 0.05));
    if (s.contains('physic')) return (t.green, t.green.withValues(alpha: 0.05));
    if (s.contains('chemis')) return (t.violet, t.violet.withValues(alpha: 0.05));
    if (s.contains('urdu')) return (t.amber, t.amber.withValues(alpha: 0.05));
    if (s.contains('english') || s.contains('eng')) return (t.red, t.red.withValues(alpha: 0.05));
    return (t.royalLight, t.royalLight.withValues(alpha: 0.05));
  }



  /// The class's name, from the school's live section list — the same list the
  /// attendance and directory pickers use. It used to look the id up in the
  /// offline `seedClasses` constant, so every live class fell through to the
  /// raw id.
  String _getClassDisplayName(WidgetRef ref, String classId) {
    final classes = ref.watch(teacherClassesProvider).valueOrNull ?? const [];
    final cleanId = classId.toLowerCase();
    for (final c in classes) {
      if (c.id == classId || c.id.toLowerCase() == cleanId) return c.name;
    }
    return classId.toUpperCase().replaceAll('CLS-', 'Class ');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    if (slot == null) {
      return Container(
        height: 72,
        decoration: BoxDecoration(
          color: t.bg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: t.border),
        ),
        child: Center(
          child: Text(
            'Free Period',
            style: TextStyle(
              color: t.grayLt,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
    }

    final (borderCol, bgCol) = _colorsForSubject(context, slot!.subjectName);

    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: bgCol,
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(color: borderCol, width: 3.5),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            slot!.subjectName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: t.text,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            _getClassDisplayName(ref, slot!.classId),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: t.gray,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            slot!.room,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: t.grayLt,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _DayVerticalView extends StatelessWidget {
  const _DayVerticalView({
    required this.slots,
    required this.selectedDay,
    required this.onDaySelected,
  });

  final List<TimetableSlot> slots;
  final int selectedDay;
  final ValueChanged<int> onDaySelected;

  int _periodIndexForSlot(TimetableSlot slot) {
    final start = slot.startTime.replaceAll(':', '');
    if (start.startsWith('0800') || start.startsWith('800')) return 0;
    if (start.startsWith('0850') || start.startsWith('850')) return 1;
    if (start.startsWith('0940') || start.startsWith('940')) return 2;
    if (start.startsWith('1100')) return 3;
    if (start.startsWith('1150')) return 4;
    if (start.startsWith('1330') || start.startsWith('0130') || start.startsWith('130')) return 5;
    return -1;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final todayWeekday = DateTime.now().weekday;

    final daySlots = slots.where((s) => s.weekday == selectedDay).toList();
    final Map<int, TimetableSlot> dayGrid = {};
    for (final s in daySlots) {
      final periodIdx = _periodIndexForSlot(s);
      if (periodIdx != -1) {
        dayGrid[periodIdx] = s;
      }
    }

    return Column(
      children: [
        // Day selector row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (int day = 1; day <= 5; day++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    onTap: () => onDaySelected(day),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: selectedDay == day ? t.royal : t.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selectedDay == day ? t.royal : t.border,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _weekdayNames[day]!,
                            style: TextStyle(
                              color: selectedDay == day ? Colors.white : t.text,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          if (day == todayWeekday) ...[
                            const SizedBox(height: 4),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: Colors.amber,
                                shape: BoxShape.circle,
                              ),
                            )
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        // Day vertical periods
        Container(
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(t.radius),
            border: Border.all(color: t.border),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _periodLabels.length,
            separatorBuilder: (context, idx) => Divider(height: 1, color: t.border2),
            itemBuilder: (context, idx) {
              final slot = dayGrid[idx];
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    SizedBox(
                      width: 100,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _periodLabels[idx].$1,
                            style: TextStyle(
                              color: t.text,
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _periodLabels[idx].$2,
                            style: TextStyle(color: t.gray, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _SlotCard(slot: slot),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
