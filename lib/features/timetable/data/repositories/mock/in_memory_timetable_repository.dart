/// Phase-1 in-memory [TimetableRepository] — a canned weekly timetable, no
/// backend. Swapped for a Supabase-backed impl in Phase 2.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../domain/entities/timetable_slot.dart';
import '../../../domain/repositories/timetable_repository.dart';

class InMemoryTimetableRepository implements TimetableRepository {
  @override
  Future<Either<Failure, List<TimetableSlot>>> slotsForClass(
    String classId,
  ) async {
    const periods = [
      ('08:00', '08:45'),
      ('08:45', '09:30'),
      ('09:30', '10:15'),
      ('10:45', '11:30'),
      ('11:30', '12:15'),
    ];
    const grid = <int, List<(String, String)>>{
      1: [
        ('Mathematics', 'Mr. Aslam'),
        ('English', 'Ms. Farah'),
        ('Science', 'Mr. Kamran'),
        ('Urdu', 'Ms. Nida'),
        ('Islamiat', 'Mr. Tariq'),
      ],
      2: [
        ('English', 'Ms. Farah'),
        ('Mathematics', 'Mr. Aslam'),
        ('Computer', 'Ms. Sana'),
        ('Science', 'Mr. Kamran'),
        ('Art', 'Ms. Hina'),
      ],
      3: [
        ('Science', 'Mr. Kamran'),
        ('Urdu', 'Ms. Nida'),
        ('Mathematics', 'Mr. Aslam'),
        ('English', 'Ms. Farah'),
        ('PE', 'Mr. Bilal'),
      ],
      4: [
        ('Computer', 'Ms. Sana'),
        ('Science', 'Mr. Kamran'),
        ('English', 'Ms. Farah'),
        ('Mathematics', 'Mr. Aslam'),
        ('Urdu', 'Ms. Nida'),
      ],
      5: [
        ('Islamiat', 'Mr. Tariq'),
        ('Mathematics', 'Mr. Aslam'),
        ('Art', 'Ms. Hina'),
        ('Science', 'Mr. Kamran'),
        ('English', 'Ms. Farah'),
      ],
    };

    final slots = <TimetableSlot>[];
    var seq = 0;
    grid.forEach((weekday, subjects) {
      for (var i = 0; i < subjects.length; i++) {
        final (subject, teacher) = subjects[i];
        final (start, end) = periods[i];
        seq++;
        slots.add(
          TimetableSlot(
            id: 'slot-$seq',
            classId: classId,
            weekday: weekday,
            startTime: start,
            endTime: end,
            subjectName: subject,
            teacherName: teacher,
          ),
        );
      }
    });
    return Right(slots);
  }
}
