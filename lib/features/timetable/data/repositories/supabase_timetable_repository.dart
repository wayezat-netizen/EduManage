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

  static const _selectWithJoins =
      'id, class_id, weekday, start_time, end_time, room, '
      'subjects!timetable_slots_subject_id_fkey(name), '
      'staff!timetable_slots_teacher_id_fkey(id, full_name)';

  List<TimetableSlot> _buildSlots(List<Map<String, dynamic>> rows) {
    final slots = <TimetableSlot>[];
    for (final r in rows) {
      final staff = r['staff'] as Map<String, dynamic>?;
      final subject = r['subjects'] as Map<String, dynamic>?;
      final teacherId = staff?['id'] as String?;
      final teacherName = staff?['full_name'] as String?;
      final subjectName = subject?['name'] as String?;
      if (teacherId == null || teacherName == null || subjectName == null) {
        continue;
      }

      slots.add(
        TimetableSlot(
          id: r['id'] as String,
          classId: r['class_id'] as String,
          weekday: r['weekday'] as int,
          startTime: r['start_time'].toString(),
          endTime: r['end_time'].toString(),
          subjectName: subjectName,
          teacherId: teacherId,
          teacherName: teacherName,
          room: r['room'] as String? ?? '',
        ),
      );
    }
    return slots;
  }

  @override
  Future<Either<Failure, List<TimetableSlot>>> slotsForClass(
    String classId,
  ) async {
    try {
      final rows = await _client
        .from('timetable_slots')
          .select(_selectWithJoins)
          .eq('class_id', classId)
          .isFilter('deleted_at', null)
        .order('weekday')
        .order('start_time');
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
        .from('timetable_slots')
          .select(_selectWithJoins)
          .eq('teacher_id', teacherId)
          .isFilter('deleted_at', null)
        .order('weekday')
        .order('start_time');
      return Right(_buildSlots((rows as List).cast<Map<String, dynamic>>()));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
