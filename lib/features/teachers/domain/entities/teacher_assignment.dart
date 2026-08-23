/// Domain entity — a teacher's assignment to teach one subject to one class,
/// optionally scoped to a curriculum track and to a timetable slot. Pure Dart.
/// Corresponds to a row in `teacher_subject_assignments`; `subjectName` /
/// `className` are denormalized labels stored on the row itself (the table has
/// no FK to `subjects` / `sections` to join through).
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'teacher_assignment.freezed.dart';

@freezed
class TeacherAssignment with _$TeacherAssignment {
  const TeacherAssignment._();

  const factory TeacherAssignment({
    required String id,
    required String staffId,
    required String subjectId,
    required String subjectName,
    required String classId,
    required String className,
    String? curriculumType,

    /// Timetable slot: ISO weekday (1 = Monday), period label, room.
    int? weekday,
    String? period,
    String? room,
  }) = _TeacherAssignment;

  static const _weekdayNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  /// "Mon P1 · Room 101" — the parts that are recorded, or empty.
  String get slotLabel {
    final day = (weekday != null && weekday! >= 1 && weekday! <= 7)
        ? _weekdayNames[weekday! - 1]
        : null;
    final head = [day, period].whereType<String>().join(' ');
    final tail = (room ?? '').trim();
    return [
      if (head.isNotEmpty) head,
      if (tail.isNotEmpty) tail,
    ].join(' · ');
  }

  /// The class plus its timetable slot, e.g. "9-A (Mon P1 · Room 101)".
  String get classWithSlot =>
      slotLabel.isEmpty ? className : '$className ($slotLabel)';

  /// True when this assignment is for the given class.
  ///
  /// Matched on the id, and then on the denormalised class name, because the
  /// offline seed's class ids and the live `sections` ids are different values
  /// for the same class. Every screen that asks "which classes does this
  /// teacher have?" — My Classes, CMR, Monthly Remarks, messaging's class
  /// teacher lookup — decides it here, so they cannot drift apart.
  bool coversClass(String classId, String className) {
    if (this.classId.isNotEmpty && this.classId == classId) return true;
    final other = className.trim().toLowerCase();
    return other.isNotEmpty && this.className.trim().toLowerCase() == other;
  }
}
