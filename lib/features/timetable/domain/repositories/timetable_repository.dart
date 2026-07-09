/// Shared repository interface (domain) for the timetable. Consumed by the
/// Student, Teacher and Admin timetable views. Presentation depends on this.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/timetable_slot.dart';

abstract class TimetableRepository {
  /// All slots for a class, ordered by weekday + start time.
  Future<Either<Failure, List<TimetableSlot>>> slotsForClass(String classId);
}
