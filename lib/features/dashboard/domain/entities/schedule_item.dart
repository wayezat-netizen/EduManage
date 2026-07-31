/// A single entry in the admin dashboard's "Today's Schedule" rail card —
/// one row per event/class/meeting happening today.
library;

/// Category used to pick an accent color + icon for a [ScheduleItem] in the
/// dashboard's schedule card (see `_scheduleColor` / `_scheduleIcon` in
/// dashboard_page.dart).
enum ScheduleCategory {
  assembly,
  staff,
  admissions,
  meeting,
  inspection,
  transport,
  event,
}

/// One row shown in the "Today's Schedule" card.
class ScheduleItem {
  const ScheduleItem({
    required this.initials,
    required this.title,
    required this.time,
    required this.category,
  });

  /// Short 1-2 letter/word tag shown in the leading avatar circle
  /// (e.g. "AS" for Assembly, "PT" for Parent-Teacher meeting).
  final String initials;

  /// Title of the schedule entry (e.g. "Morning Assembly").
  final String title;

  /// Display time string (e.g. "8:00 AM").
  final String time;

  /// Category used to color-code this entry in the UI.
  final ScheduleCategory category;
}