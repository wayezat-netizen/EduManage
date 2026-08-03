/// Supabase-backed [StaffRepository].
///
/// NOTE: Phase-2 (real backend) implementation — Phase 1 wires the in-memory
/// [InMemoryStaffRepository] (see `staff_providers.dart`). Every remote call is
/// wrapped in [guard]; there is no bespoke try/catch here. RLS (migration 0006)
/// is the server-side authority — admin-only writes, tenant-scoped reads.
library;

import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/staff.dart';
import '../../domain/entities/teacher_assignment.dart';
import '../../domain/repositories/staff_repository.dart';
import '../datasources/staff_remote_data_source.dart';
import '../dtos/teacher_assignment_dto.dart';

class StaffRepositoryImpl implements StaffRepository {
  StaffRepositoryImpl(this._staff, this._assignments);

  final StaffRemoteDataSource _staff;
  final TeacherAssignmentRemoteDataSource _assignments;

  /// Columns selected from `teacher_subject_assignments`.
  ///
  /// `subject_name` / `class_name` are denormalized text columns on the row
  /// itself — the table carries no FK to `subjects` / `sections`, so there is
  /// no relationship for PostgREST to embed-join through.
  static const _assignmentColumns =
      'id, staff_id, subject_id, subject_name, class_id, class_name, '
      'curriculum_type';

  /// The timetable slot arrives with migration `0008_live_schema_reconcile`.
  /// Until that is applied the table has none of these columns, so both the
  /// read and the write degrade to the base set instead of failing outright.
  static const _slotColumns = <String>['weekday', 'period', 'room'];

  /// Null = not yet probed, false = 0008 not applied on this database.
  static bool? _hasSlotColumns;

  /// Runs [attempt] with the slot columns, retrying without them the first
  /// time Postgres reports one as undefined (SQLSTATE 42703).
  Future<T> _withSlotColumns<T>(Future<T> Function(bool useSlots) attempt) async {
    if (_hasSlotColumns == false) return attempt(false);
    try {
      final result = await attempt(true);
      _hasSlotColumns = true;
      return result;
    } on PostgrestException catch (e) {
      if (e.code != '42703') rethrow;
      _hasSlotColumns = false;
      return attempt(false);
    }
  }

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
    final rows = await _withSlotColumns(
      (useSlots) => _assignments.client
          .from(Tables.teacherAssignments)
          .select(
            useSlots
                ? '$_assignmentColumns, ${_slotColumns.join(', ')}'
                : _assignmentColumns,
          )
          .eq('staff_id', staffId)
          .isFilter('deleted_at', null)
          .order('created_at', ascending: false),
    );
    return [
      for (final row in rows) TeacherAssignmentDto.fromJson(row).toEntity(),
    ];
  });

  /// Persists to `teacher_subject_assignments`. The table has no `school_id`
  /// column — it is tenant-scoped through `staff_id` — and no FK to
  /// `subjects` / `sections`, so the display labels are stored on the row.
  /// Missing labels are resolved from the catalogue rather than left blank.
  @override
  Future<Either<Failure, TeacherAssignment>> addAssignment({
    required String staffId,
    required String subjectId,
    required String classId,
    String? curriculumType,
    String? subjectName,
    String? className,
    int? weekday,
    String? period,
    String? room,
  }) => guard(() async {
    final resolvedSubject =
        subjectName ?? await _lookupName(Tables.subjects, subjectId);
    final resolvedClass =
        className ?? await _lookupName(Tables.sections, classId);
    final dto = await _withSlotColumns(
      (useSlots) => _assignments.insert({
        'staff_id': staffId,
        'subject_id': subjectId,
        'subject_name': resolvedSubject,
        'class_id': classId,
        'class_name': resolvedClass,
        'curriculum_type': ?curriculumType,
        if (useSlots) ...{
          'weekday': ?weekday,
          'period': ?period,
          'room': ?room,
        },
      }),
    );
    return dto.toEntity();
  });

  /// Best-effort label lookup for a denormalized name column.
  Future<String?> _lookupName(String table, String id) async {
    final rows = await _assignments.client
        .from(table)
        .select('name')
        .eq('id', id)
        .limit(1);
    return rows.isEmpty ? null : rows.first['name'] as String?;
  }

  @override
  Future<Either<Failure, Unit>> removeAssignment(String assignmentId) =>
      guard(() async {
        await _assignments.softDelete(assignmentId);
        return unit;
      });
}
