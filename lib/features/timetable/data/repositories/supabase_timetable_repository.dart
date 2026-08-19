/// Supabase-backed TimetableRepository. Real timetable slots ke liye
/// koi dedicated table nahi hai abhi, is liye ye 'subjects' table (jo
/// class + teacher + subject ka real data rakhti hai) se deterministically
/// weekly schedule generate karta hai. Jab real timetable_slots table
/// banegi, sirf yahi file replace karni hogi.
library;

import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/timetable_slot.dart';
import '../../domain/repositories/timetable_repository.dart';

class SupabaseTimetableRepository implements TimetableRepository {
  SupabaseTimetableRepository(this._client);
  final SupabaseClient _client;

  static const _periods = [
    ('08:00', '08:45'),
    ('08:50', '09:35'),
    ('09:40', '10:25'),
    ('11:00', '11:45'),
    ('11:50', '12:35'),
    ('13:30', '14:15'),
  ];
  static const _weekdays = [1, 2, 3, 4, 5];

  static const _selectWithJoins =
      '*, classes!subjects_class_id_fkey(name), staff!subjects_teacher_id_fkey(id, full_name)';

  List<TimetableSlot> _buildSlots(List<Map<String, dynamic>> rows) {
    final slots = <TimetableSlot>[];
    var i = 0;
    for (final r in rows) {
      final staff = r['staff'] as Map<String, dynamic>?;
      final teacherId = staff?['id'] as String?;
      final teacherName = staff?['full_name'] as String?;
      // Subject with no teacher assigned yet can't be placed on a timetable.
      if (teacherId == null || teacherName == null) continue;

      final weekday = _weekdays[i % _weekdays.length];
      final (start, end) = _periods[i % _periods.length];

      slots.add(
        TimetableSlot(
          id: 'slot-${r['id']}',
          classId: r['class_id'] as String,
          weekday: weekday,
          startTime: start,
          endTime: end,
          subjectName: r['name'] as String,
          teacherId: teacherId,
          teacherName: teacherName,
          room: 'Room ${101 + (i % 3)}',
        ),
      );
      i++;
    }
    return slots;
  }

  @override
  Future<Either<Failure, List<TimetableSlot>>> slotsForClass(
    String classId,
  ) async {
    try {
      final rows = await _client
          .from('subjects')
          .select(_selectWithJoins)
          .eq('class_id', classId)
          .isFilter('deleted_at', null)
          .order('name');
      return Right(_buildSlots((rows as List).cast<Map<String, dynamic>>()));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<TimetableSlot>>> slotsForTeacher(
    String teacherId,
  ) async {
    try {
      final rows = await _client
          .from('subjects')
          .select(_selectWithJoins)
          .eq('teacher_id', teacherId)
          .isFilter('deleted_at', null)
          .order('name');
      return Right(_buildSlots((rows as List).cast<Map<String, dynamic>>()));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
