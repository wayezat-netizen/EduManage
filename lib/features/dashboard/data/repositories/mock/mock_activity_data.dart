/// Phase-1 static seed for the Admin dashboard's Activity feed. Replaced by a
/// real cross-module activity log in Phase 2 — nothing here ships to
/// production. Uses the same student names as the shared finance/attendance
/// seed (`mock_finance_data.dart`) so the story stays consistent.
library;

import '../../../domain/entities/activity_log_entry.dart';

List<ActivityLogEntry> seedActivity() {
  final now = DateTime.now();
  DateTime minutesAgo(int m) => now.subtract(Duration(minutes: m));
  DateTime hoursAgo(int h) => now.subtract(Duration(hours: h));

  return [
    ActivityLogEntry(
      iconKey: 'payment',
      boldPrefix: 'Rs 12,000',
      text: ' in fee challans cleared for Middle 6 - A.',
      timestamp: minutesAgo(12),
    ),
    ActivityLogEntry(
      iconKey: 'admission',
      boldPrefix: "Ayaan Khan's",
      text: ' admission was approved by the registrar.',
      timestamp: minutesAgo(48),
    ),
    ActivityLogEntry(
      iconKey: 'exam',
      boldPrefix: 'Mid-term datesheet',
      text: ' published for 6 subjects.',
      timestamp: hoursAgo(2),
    ),
    ActivityLogEntry(
      iconKey: 'attendance',
      boldPrefix: 'Attendance',
      text: ' locked for 42 sections — 3 pending.',
      timestamp: hoursAgo(3),
    ),
    ActivityLogEntry(
      iconKey: 'notice',
      boldPrefix: 'A new notice',
      text: ' was published to all classes.',
      timestamp: hoursAgo(5),
    ),
  ];
}
