import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'app_card.dart';

/// Design-system pieces for the bold admin dashboard's right rail and hero
/// strip (mirrors `resources/design_bold_dashboard.html`). All colors/radii
/// come from [AppTokens] so they stay on-theme (vivid-blue) in every theme.

// ---------------------------------------------------------------------------
// Feature card — the dark gradient "hero" strip (e.g. Transport monitoring).
// ---------------------------------------------------------------------------

/// A pill action inside a [FeatureCard].
class FeatureAction {
  const FeatureAction({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
}

/// Deep gradient hero card: title + subtitle over a navy→blue gradient with a
/// soft corner glow and a row of glassy pill actions.
class FeatureCard extends StatelessWidget {
  const FeatureCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.leadingIcon,
    this.actions = const [],
  });

  final String title;
  final String subtitle;
  final IconData? leadingIcon;
  final List<FeatureAction> actions;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(t.radiusLg),
        boxShadow: [
          BoxShadow(
            color: t.featureGradient.last.withValues(alpha: 0.22),
            blurRadius: 22,
            offset: const Offset(0, 12),
            spreadRadius: -12,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(t.radiusLg),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: t.featureGradient,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -40,
                right: -30,
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        t.royalLight.withValues(alpha: 0.30),
                        t.royalLight.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (leadingIcon != null) ...[
                          Icon(leadingIcon, color: Colors.white, size: 20),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Text(
                            title,
                            style: AppFont.display(
                              const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                    if (actions.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [for (final a in actions) _pill(a)],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pill(FeatureAction a) {
    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: a.onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(a.icon, color: Colors.white, size: 15),
              const SizedBox(width: 7),
              Text(
                a.label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Mini calendar — a month grid with today highlighted + colored day markers.
// ---------------------------------------------------------------------------

/// A compact month calendar for the dashboard rail. [markers] maps a
/// day-of-month to the dot color shown under it (e.g. events).
class MiniCalendarCard extends StatelessWidget {
  const MiniCalendarCard({
    super.key,
    this.month,
    this.today,
    this.markers = const {},
  });

  final DateTime? month;
  final DateTime? today;
  final Map<int, Color> markers;

  static const _dow = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
  static const _months = [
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

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final now = today ?? DateTime.now();
    final m = month ?? DateTime(now.year, now.month);
    final firstDay = DateTime(m.year, m.month, 1);
    // Sunday-first grid: DateTime.weekday is Mon=1..Sun=7 → leading blanks.
    final lead = firstDay.weekday % 7;
    final daysIn = DateTime(m.year, m.month + 1, 0).day;
    final isThisMonth = now.year == m.year && now.month == m.month;

    final cells = <Widget>[];
    for (var i = 0; i < lead; i++) {
      cells.add(const SizedBox.shrink());
    }
    for (var d = 1; d <= daysIn; d++) {
      cells.add(
        _day(t, d, isToday: isThisMonth && d == now.day, marker: markers[d]),
      );
    }
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox.shrink());
    }

    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_months[m.month - 1]} ${m.year}',
                  style: AppFont.display(
                    TextStyle(
                      color: t.text,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              _navBox(t, Icons.chevron_left_rounded),
              const SizedBox(width: 6),
              _navBox(t, Icons.chevron_right_rounded),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final d in _dow)
                Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: TextStyle(
                        color: t.grayLt,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var row = 0; row < cells.length / 7; row++)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Row(
                children: [
                  for (var col = 0; col < 7; col++)
                    Expanded(child: cells[row * 7 + col]),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _navBox(AppTokens t, IconData icon) => Container(
    width: 26,
    height: 26,
    decoration: BoxDecoration(
      border: Border.all(color: t.border),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Icon(icon, size: 16, color: t.gray),
  );

  Widget _day(AppTokens t, int day, {required bool isToday, Color? marker}) {
    return AspectRatio(
      aspectRatio: 1,
      child: Center(
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            gradient: isToday
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: t.gradientBlue,
                  )
                : null,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                '$day',
                style: TextStyle(
                  color: isToday
                      ? Colors.white
                      : t.text.withValues(alpha: 0.82),
                  fontSize: 12,
                  fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              if (marker != null && !isToday)
                Positioned(
                  bottom: 4,
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: marker,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Schedule card — "Today's Schedule" agenda list.
// ---------------------------------------------------------------------------

/// One row in a [ScheduleCard].
class ScheduleEntry {
  const ScheduleEntry({
    required this.initials,
    required this.title,
    required this.time,
    required this.color,
  });

  final String initials;
  final String title;
  final String time;

  /// Accent color for the left bar + the avatar (a 2-stop gradient is derived).
  final Color color;
}

/// A titled agenda list: colored bar + gradient avatar + title + time per row.
class ScheduleCard extends StatelessWidget {
  const ScheduleCard({super.key, required this.title, required this.entries});

  final String title;
  final List<ScheduleEntry> entries;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppFont.display(
              TextStyle(
                color: t.text,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 4),
          for (var i = 0; i < entries.length; i++)
            _row(t, entries[i], first: i == 0),
        ],
      ),
    );
  }

  Widget _row(AppTokens t, ScheduleEntry e, {required bool first}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: t.border)),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 36,
            decoration: BoxDecoration(
              color: e.color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(e.color, Colors.white, 0.18)!,
                  Color.lerp(e.color, Colors.black, 0.14)!,
                ],
              ),
            ),
            child: Text(
              e.initials,
              style: AppFont.display(
                const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  e.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: t.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(e.time, style: TextStyle(color: t.gray, fontSize: 11.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
