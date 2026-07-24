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
    required String teacherId,
    required String teacherName,
    @Default('') String room,
  }) = _TimetableSlot;
}
