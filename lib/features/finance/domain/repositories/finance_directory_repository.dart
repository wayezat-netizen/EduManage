/// Repository interface (domain layer) for the finance module's read-only view
/// of classes and students — the pickers and work queues (New Classes / New
/// Admission) need to know the full roster to compute "who has no plan yet".
///
/// In Phase 2 this is backed by Ayesha's `class_sections` / `students` tables
/// (read-only); for Phase 1 it's an in-memory seed so finance builds without a
/// cross-module dependency (build_plan §4C integration note).
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/finance_refs.dart';

abstract class FinanceDirectoryRepository {
  /// Every class/section in the school.
  Future<Either<Failure, List<ClassRef>>> fetchClasses();

  /// Every enrolled student in the school.
  Future<Either<Failure, List<StudentRef>>> fetchStudents();
}
