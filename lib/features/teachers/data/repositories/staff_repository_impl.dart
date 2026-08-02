/// Supabase-backed [StaffRepository].
///
/// NOTE: Phase-2 (real backend) implementation — Phase 1 wires the in-memory
/// [InMemoryStaffRepository] (see `staff_providers.dart`). Every remote call is
/// wrapped in [guard]; there is no bespoke try/catch here. RLS (migration 0006)
/// is the server-side authority — admin-only writes, tenant-scoped reads.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/staff.dart';
import '../../domain/entities/teacher_assignment.dart';
import '../../domain/repositories/staff_repository.dart';
import '../datasources/staff_remote_data_source.dart';

class StaffRepositoryImpl implements StaffRepository {
  StaffRepositoryImpl(this._staff, this._assignments);

  final StaffRemoteDataSource _staff;
  final TeacherAssignmentRemoteDataSource _assignments;

  /// Columns selected from `teacher_subject_assignments`.
  ///
  /// `subject_name` / `class_name` are denormalized text columns on the row
  /// itself — there is no `subjects` / `class_sections` join to embed.
  static const _assignmentColumns =
      'id, staff_id, subject_id, class_id, curriculum_type, '
      'subjects(name), class_sections(name)';

  String _dateOnly(DateTime d) =>
      DateTime(d.year, d.month, d.day).toIso8601String().split('T').first;

  Map<String, dynamic> _writeColumns(Staff s) => {
    'school_id': s.schoolId,
    'full_name': s.fullName,
    'post': s.post,
    'privilege': s.privilege,
    'status': s.status,
    if (s.email != null) 'email': s.email,
    if (s.phone != null) 'phone': s.phone,
    if (s.gender != null) 'gender': s.gender,
    if (s.qualification != null) 'qualification': s.qualification,
    if (s.experienceYears != null) 'experience_years': s.experienceYears,
    if (s.joiningDate != null) 'joining_date': _dateOnly(s.joiningDate!),
    if (s.pictureUrl != null) 'avatar_url': s.pictureUrl,
  };

  @override
  Future<Either<Failure, List<Staff>>> fetchStaff() => guard(() async {
    final rows = await _staff.fetchAll(size: 200);
    return rows.map((d) => d.toEntity()).toList();
  });

  @override
  Future<Either<Failure, Staff>> addStaff(Staff staff) => guard(() async {
    final dto = await _staff.insert(_writeColumns(staff));
    return dto.toEntity();
  });

  @override
  Future<Either<Failure, Staff>> updateStaff(Staff staff) => guard(() async {
    final dto = await _staff.update(staff.id, {
      ..._writeColumns(staff),
      'updated_at': DateTime.now().toIso8601String(),
    });
    return dto.toEntity();
  });

  @override
  Future<Either<Failure, Staff>> setStatus({
    required String staffId,
    required String status,
  }) => guard(() async {
    final dto = await _staff.update(staffId, {
      'status': status,
      'updated_at': DateTime.now().toIso8601String(),
    });
    return dto.toEntity();
  });

  @override
  Future<Either<Failure, List<TeacherAssignment>>> fetchAssignments(
    String staffId,
  ) => guard(() async {
    final rows = await _assignments.client
        .from(Tables.teacherAssignments)
        .select(_assignmentColumns)
        .eq('staff_id', staffId)
        .isFilter('deleted_at', null)
        .order('created_at', ascending: false);
    return rows.map((r) {
      final subject = r['subjects'] as Map<String, dynamic>?;
      final schoolClass = r['class_sections'] as Map<String, dynamic>?;
      return TeacherAssignment(
        id: r['id'] as String,
        staffId: r['staff_id'] as String,
        subjectId: r['subject_id'] as String,
        subjectName: subject?['name'] as String? ?? '—',
        classId: r['class_id'] as String,
        className: schoolClass?['name'] as String? ?? '—',
        curriculumType: r['curriculum_type'] as String?,
      );
    }).toList();
  });

  @override
  Future<Either<Failure, TeacherAssignment>> addAssignment({
    required String staffId,
    required String subjectId,
    required String classId,
    String? curriculumType,
  }) => guard(() async {
    // school_id is resolved server-side via the staff row's tenant; the
    // client passes the FK ids only. RLS validates the tenant + admin role.
    final staffRow = await _assignments.client
        .from(Tables.staff)
        .select('school_id')
        .eq('id', staffId)
        .single();
    final dto = await _assignments.insert({
      'school_id': staffRow['school_id'],
      'staff_id': staffId,
      'subject_id': subjectId,
      'class_id': classId,
      if (curriculumType != null) 'curriculum_type': curriculumType,
    });
    return dto.toEntity();
  });

  @override
  Future<Either<Failure, Unit>> removeAssignment(String assignmentId) =>
      guard(() async {
        await _assignments.softDelete(assignmentId);
        return unit;
      });
}
