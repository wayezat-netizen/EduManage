library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/timetable_slot.dart';

abstract class TimetableRepository {
  Future<Either<Failure, List<TimetableSlot>>> slotsForClass(String classId);
  Future<Either<Failure, List<TimetableSlot>>> slotsForTeacher(String teacherId);
}
