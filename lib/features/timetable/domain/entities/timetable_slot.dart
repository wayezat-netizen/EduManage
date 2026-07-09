/// Domain entity — one recurring period on a weekday. Shared module rendered for
/// every role (build_plan §3). Pure Dart. `weekday` is 1=Mon … 7=Sun; times are
/// `HH:mm` strings.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'timetable_slot.freezed.dart';

@freezed
class TimetableSlot with _$TimetableSlot {
  const factory TimetableSlot({
    required String id,
    required String classId,
    required int weekday,
    required String startTime,
    required String endTime,
    required String subjectName,
    required String teacherName,
  }) = _TimetableSlot;
}
