/// Domain value object — one event on the Admin dashboard's Activity feed
/// (a payment, an admission decision, an exam publish, a notice, …). Kept
/// Flutter-free: [iconKey] is mapped to an [IconData] + tint only in the
/// presentation layer.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'activity_log_entry.freezed.dart';

@freezed
class ActivityLogEntry with _$ActivityLogEntry {
  const factory ActivityLogEntry({
    required String iconKey,
    required String boldPrefix,
    required String text,
    required DateTime timestamp,
  }) = _ActivityLogEntry;
}
