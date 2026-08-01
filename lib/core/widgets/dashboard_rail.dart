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

/// Laid-out height of one agenda row, measured (57px for the first, 58px for
/// each one after it — the extra pixel is the divider). Used to work out how
/// many rows fit the height the rail hands this card.
///
/// Note it is the title+time text column that sets this, not the 32px avatar:
/// 13px title + 2px gap + 11.5px time lays out to ~40px, so the row is taller
/// than the avatar suggests. Deriving it from the avatar gives 51 and silently
/// overflows by a few pixels per row — measure this again if the row's type
/// sizes change.
const double _scheduleRowHeight = 58;

/// Laid-out height of the "view all" footer link — measured (31px: 12.5px text
/// with 6px padding either side, plus the InkWell's own rounding). Measured the
/// same way as [_scheduleRowHeight]; re-check if the link's type or padding
/// changes. Estimating it low silently costs a pixel of overflow.
const double _footerHeight = 31;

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
    List<Widget> rowsFor(int count) => [
      for (var i = 0; i < count; i++) _row(t, entries[i], first: i == 0),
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
                // Render only the rows that actually fit. The dashboard is a
                // fixed, non-scrolling page, so a rail shorter than the agenda
                // has to drop entries rather than overflow — the footer link is
                // already there to reach the rest.
                //
                // The measurement happens *inside* the Expanded rather than
                // from the card's own height, so the header is subtracted by
                // the layout itself rather than estimated. The footer is now
                // measured within that same space (see below), which is what
                // lets the card drop it instead of overflowing.
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, rc) {
                      // The footer lives INSIDE the measured area, not after it.
                      // Sitting outside, it was a fixed cost the Expanded could
                      // not shrink below: on a short window (1280x620) the
                      // header plus footer alone exceeded the card and it
                      // overflowed by 8px. Now it is dropped exactly like the
                      // rows it sits under, and the card can never overflow.
                      final canFooter =
                          footer != null &&
                          rc.maxHeight >= _footerHeight + _scheduleRowHeight;
                      final rowSpace =
                          rc.maxHeight - (canFooter ? _footerHeight : 0);
                      // n rows occupy `58n - 1` (every row after the first adds
                      // a 1px divider), so n <= (H + 1) / 58.
                      final fits = ((rowSpace + 1) / _scheduleRowHeight)
                          .floor()
                          .clamp(0, entries.length);
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          ...rowsFor(fits),
                          if (canFooter) footer,
                        ],
                      );
                    },
                  ),
                ),
              ],
            );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              header,
              const SizedBox(height: 4),
              ...rowsFor(entries.length),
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
