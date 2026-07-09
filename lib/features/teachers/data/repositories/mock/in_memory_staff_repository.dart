/// Phase-1 in-memory [StaffRepository] — canned data, no backend. Lets the
/// Teachers/Staff UI be built and demoed before Supabase tables/RLS are wired.
/// Swapped for [StaffRepositoryImpl] in Phase 2 (see `staff_providers.dart`).
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../domain/entities/staff.dart';
import '../../../domain/entities/teacher_assignment.dart';
import '../../../domain/repositories/staff_repository.dart';
import 'mock_staff_data.dart';

class InMemoryStaffRepository implements StaffRepository {
  InMemoryStaffRepository()
      : _staff = seedStaff(),
        _assignments = seedAssignments();

  final List<Staff> _staff;
  final List<TeacherAssignment> _assignments;
  var _seq = 100;

  @override
  Future<Either<Failure, List<Staff>>> fetchStaff() async =>
      Right(List.unmodifiable(_staff));

  @override
  Future<Either<Failure, Staff>> addStaff(Staff staff) async {
    _seq++;
    final created = staff.copyWith(id: 'staff-$_seq');
    _staff.insert(0, created);
    return Right(created);
  }

  @override
  Future<Either<Failure, Staff>> updateStaff(Staff staff) async {
    final i = _staff.indexWhere((s) => s.id == staff.id);
    if (i == -1) return const Left(ServerFailure('Staff not found.'));
    _staff[i] = staff;
    return Right(staff);
  }

  @override
  Future<Either<Failure, Staff>> setStatus({
    required String staffId,
    required String status,
  }) async {
    final i = _staff.indexWhere((s) => s.id == staffId);
    if (i == -1) return const Left(ServerFailure('Staff not found.'));
    final updated = _staff[i].copyWith(status: status);
    _staff[i] = updated;
    return Right(updated);
  }

  @override
  Future<Either<Failure, List<TeacherAssignment>>> fetchAssignments(
    String staffId,
  ) async =>
      Right(
        List.unmodifiable(_assignments.where((a) => a.staffId == staffId)),
      );

  @override
  Future<Either<Failure, TeacherAssignment>> addAssignment({
    required String staffId,
    required String subjectId,
    required String classId,
    String? curriculumType,
  }) async {
    if (_assignments.any((a) =>
        a.staffId == staffId &&
        a.subjectId == subjectId &&
        a.classId == classId)) {
      return const Left(
        ValidationFailure('That subject is already assigned for this class.'),
      );
    }
    _seq++;
    final created = TeacherAssignment(
      id: 'asg-$_seq',
      staffId: staffId,
      subjectId: subjectId,
      subjectName: subjectId, // no subject catalog in mock — echo the id
      classId: classId,
      className: classId,
      curriculumType: curriculumType,
    );
    _assignments.add(created);
    return Right(created);
  }

  @override
  Future<Either<Failure, Unit>> removeAssignment(String assignmentId) async {
    _assignments.removeWhere((a) => a.id == assignmentId);
    return const Right(unit);
  }
}
