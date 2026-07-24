/// Phase-1 in-memory TimetableRepository -- derives its weekly slots from
/// the real staff assignment data (seedAssignments / seedStaff) instead of
/// an independent hardcoded grid. This is the single-source-of-truth link:
/// whatever Admin assigns via Staff -> Subject Assignment is what appears
/// here for both Teacher and Student. Swapped for Supabase in Phase 2.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../../teachers/data/repositories/mock/mock_staff_data.dart';
import '../../../domain/entities/timetable_slot.dart';
import '../../../domain/repositories/timetable_repository.dart';

class InMemoryTimetableRepository implements TimetableRepository {
  static const _periodTimes = [
    ('08:00', '08:45'),
    ('08:50', '09:35'),
    ('09:40', '10:25'),
    ('11:00', '11:45'),
    ('11:50', '12:35'),
    ('13:30', '14:15'),
  ];
  static const _weekdays = [1, 2, 3, 4, 5];

  static const _periodMap = {
    'P1': ('08:00', '08:45'),
    'P2': ('08:50', '09:35'),
    'P3': ('09:40', '10:25'),
    'P4': ('11:00', '11:45'),
    'P5': ('11:50', '12:35'),
    'P6': ('13:30', '14:15'),
  };

  List<TimetableSlot>? _cache;

  List<TimetableSlot> _buildSlots() {
    if (_cache != null) return _cache!;

    final staff = seedStaff();
    final assignments = seedAssignments();

    final slots = <TimetableSlot>[];
    for (var i = 0; i < assignments.length; i++) {
      final assignment = assignments[i];
      final teacher = staff.where((s) => s.id == assignment.staffId).firstOrNull;
      if (teacher == null) continue;

      final parts = assignment.classId.split('|');
      if (parts.length >= 4) {
        final baseClassId = parts[0];
        final weekday = int.tryParse(parts[1]) ?? 1;
        final periodKey = parts[2];
        final room = parts[3];
        final (start, end) = _periodMap[periodKey] ?? ('08:00', '08:45');

        slots.add(
          TimetableSlot(
            id: 'slot-${assignment.id}',
            classId: baseClassId,
            weekday: weekday,
            startTime: start,
            endTime: end,
            subjectName: assignment.subjectName,
            teacherId: teacher.id,
            teacherName: teacher.fullName,
            room: room,
          ),
        );
      } else {
        final weekday = _weekdays[i % _weekdays.length];
        final (start, end) = _periodTimes[i % _periodTimes.length];

        slots.add(
          TimetableSlot(
            id: 'slot-${assignment.id}',
            classId: assignment.classId,
            weekday: weekday,
            startTime: start,
            endTime: end,
            subjectName: assignment.subjectName,
            teacherId: teacher.id,
            teacherName: teacher.fullName,
            room: 'Room ${101 + (i % 3)}',
          ),
        );
      }
    }

    _cache = slots;
    return slots;
  }

  @override
  Future<Either<Failure, List<TimetableSlot>>> slotsForClass(String classId) async {
    final matches = _buildSlots().where((s) => s.classId == classId).toList()
      ..sort((a, b) {
        final d = a.weekday.compareTo(b.weekday);
        return d != 0 ? d : a.startTime.compareTo(b.startTime);
      });
    return Right(matches);
  }

  @override
  Future<Either<Failure, List<TimetableSlot>>> slotsForTeacher(String teacherId) async {
    final matches = _buildSlots().where((s) => s.teacherId == teacherId).toList()
      ..sort((a, b) {
        final d = a.weekday.compareTo(b.weekday);
        return d != 0 ? d : a.startTime.compareTo(b.startTime);
      });
    return Right(matches);
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}