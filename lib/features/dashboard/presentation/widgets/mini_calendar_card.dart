/// A compact month calendar for the admin dashboard's right rail. Highlights
/// important school dates (exams, sports day, holidays, meetings) and lets
/// the admin tap a highlighted day to see what it is.
///
/// Self-contained: owns its own month/year state and event data, so it drops
/// straight into any dashboard rail without extra providers. Swap `_events`
/// for a provider-backed source once you have a real SchoolCalendarEvent
/// entity/repository.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';

enum SchoolEventType { exam, sports, holiday, meeting }

class SchoolCalendarEvent {
  const SchoolCalendarEvent({required this.title, required this.type});
  final String title;
  final SchoolEventType type;
}

class MiniCalendarCard extends StatefulWidget {
  const MiniCalendarCard({super.key, this.initialMonth});

  /// Defaults to the current month if not supplied.
  final DateTime? initialMonth;

  @override
  State<MiniCalendarCard> createState() => _MiniCalendarCardState();
}

class _MiniCalendarCardState extends State<MiniCalendarCard> {
  late DateTime _visibleMonth;
  DateTime? _selectedEventDay;

  // TODO: replace with a real school-calendar provider once that module
  // exists; keys are 'yyyy-MM-dd'.
  static final Map<String, SchoolCalendarEvent> _events = {
    '2026-07-20': const SchoolCalendarEvent(
      title: 'Mid-Term Exams Begin',
      type: SchoolEventType.exam,
    ),
    '2026-07-28': const SchoolCalendarEvent(
      title: 'Sports Day Trials',
      type: SchoolEventType.sports,
    ),
    '2026-08-14': const SchoolCalendarEvent(
      title: 'Independence Day Holiday',
      type: SchoolEventType.holiday,
    ),
    '2026-09-10': const SchoolCalendarEvent(
      title: 'Annual Sports Day',
      type: SchoolEventType.sports,
    ),
    '2026-09-25': const SchoolCalendarEvent(
      title: 'Parent-Teacher Meeting',
      type: SchoolEventType.meeting,
    ),
    '2026-10-05': const SchoolCalendarEvent(
      title: 'Final Term Exams Begin',
      type: SchoolEventType.exam,
    ),
    '2026-12-20': const SchoolCalendarEvent(
      title: 'Winter Break Begins',
      type: SchoolEventType.holiday,
    ),
  };

  @override
  void initState() {
    super.initState();
    final now = widget.initialMonth ?? DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
  }

  void _shift(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
      _selectedEventDay = null;
    });
  }

  Color _colorFor(SchoolEventType type, AppTokens t) {
    switch (type) {
      case SchoolEventType.exam:
        return t.red;
      case SchoolEventType.sports:
        return t.amber;
      case SchoolEventType.holiday:
        return t.green;
      case SchoolEventType.meeting:
        return t.royal;
    }
  }

  String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    const monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final firstOfMonth = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + 1,
      0,
    ).day;
    // DateTime.weekday: Mon=1..Sun=7 — shift so the grid starts on Sunday.
    final leadingBlanks = firstOfMonth.weekday % 7;
    final today = DateTime.now();
    final selected = _selectedEventDay != null
        ? _events[_key(_selectedEventDay!)]
        : null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(t.radius),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                  style: TextStyle(
                    color: t.text,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _NavButton(
                icon: Icons.chevron_left_rounded,
                onTap: () => _shift(-1),
              ),
              const SizedBox(width: 6),
              _NavButton(
                icon: Icons.chevron_right_rounded,
                onTap: () => _shift(1),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: const ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa']
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 2),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
            ),
            itemCount: leadingBlanks + daysInMonth,
            itemBuilder: (context, index) {
              if (index < leadingBlanks) return const SizedBox.shrink();
              final day = index - leadingBlanks + 1;
              final date = DateTime(
                _visibleMonth.year,
                _visibleMonth.month,
                day,
              );
              final key = _key(date);
              final event = _events[key];
              final isToday =
                  date.year == today.year &&
                  date.month == today.month &&
                  date.day == today.day;

              return InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: event != null
                    ? () => setState(() => _selectedEventDay = date)
                    : null,
                child: Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: isToday ? t.royal : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$day',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: isToday || event != null
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: isToday ? Colors.white : t.text,
                        ),
                      ),
                      if (event != null && !isToday)
                        Container(
                          width: 5,
                          height: 5,
                          margin: const EdgeInsets.only(top: 1),
                          decoration: BoxDecoration(
                            color: _colorFor(event.type, t),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: [
              _LegendChip(color: t.red, label: 'Exam'),
              _LegendChip(color: t.amber, label: 'Sports'),
              _LegendChip(color: t.green, label: 'Holiday'),
              _LegendChip(color: t.royal, label: 'Meeting'),
            ],
          ),
          if (selected != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: t.royal.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${_key(_selectedEventDay!)} — ${selected.title}',
                style: TextStyle(
                  color: t.royal,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return InkWell(
      borderRadius: BorderRadius.circular(7),
      onTap: onTap,
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: t.royal.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Icon(icon, size: 15, color: t.royal),
      ),
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 10.5, color: Colors.grey)),
      ],
    );
  }
}
