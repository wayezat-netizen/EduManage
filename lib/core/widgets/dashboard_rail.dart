import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'app_card.dart';

/// Design-system pieces for the admin dashboard's right rail. All colors/radii
/// come from [AppTokens] so they stay on-theme in every skin.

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
    this.trailingIcon,
  });

  final String initials;
  final String title;
  final String time;

  /// Small muted glyph at the row's trailing edge (event type cue).
  final IconData? trailingIcon;

  /// Accent color for the left bar + the avatar (a 2-stop gradient is derived).
  final Color color;
}

/// A titled agenda list: colored bar + gradient avatar + title + time per row,
/// with an optional "view all" link in the footer.
class ScheduleCard extends StatelessWidget {
  const ScheduleCard({
    super.key,
    required this.title,
    required this.entries,
    this.onViewAll,
    this.viewAllLabel = 'View full schedule',
  });

  final String title;
  final List<ScheduleEntry> entries;
  final VoidCallback? onViewAll;
  final String viewAllLabel;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final header = Text(
      title,
      style: AppFont.display(
        TextStyle(color: t.text, fontSize: 15, fontWeight: FontWeight.w700),
      ),
    );
    final rows = [
      for (var i = 0; i < entries.length; i++)
        _row(t, entries[i], first: i == 0),
    ];
    final footer = onViewAll == null
        ? null
        : InkWell(
            onTap: onViewAll,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Text(
                    viewAllLabel,
                    style: TextStyle(
                      color: t.royal,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.arrow_forward_rounded, size: 14, color: t.royal),
                ],
              ),
            ),
          );

    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      child: LayoutBuilder(
        builder: (context, c) {
          // When the rail gives this card a bounded height (the one-screen
          // layout, where it's the flexible member), spread the agenda rows to
          // fill it so the card looks intentional instead of leaving a big
          // empty band. When height is unbounded (the scrolling fallback), fall
          // back to natural, top-aligned rows.
          if (c.maxHeight.isFinite) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                header,
                const SizedBox(height: 6),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: rows,
                  ),
                ),
                ?footer,
              ],
            );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              header,
              const SizedBox(height: 4),
              ...rows,
              ?footer,
            ],
          );
        },
      ),
    );
  }

  Widget _row(AppTokens t, ScheduleEntry e, {required bool first}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: t.border)),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 32,
            decoration: BoxDecoration(
              color: e.color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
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
          if (e.trailingIcon != null) ...[
            const SizedBox(width: 8),
            Icon(e.trailingIcon, size: 16, color: t.grayLt),
          ],
        ],
      ),
    );
  }
}
