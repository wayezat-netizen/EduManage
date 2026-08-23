/// Supabase-backed [RegistrationRepository] — the admission pipeline's stage-1
/// queue (`registrations`, migration 0016). Approving one inserts the student
/// through whichever [StudentRepository] the caller hands in, so approval
/// lands in the same backend the roster is read from.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../domain/entities/registration.dart';
import '../../../domain/repositories/registration_repository.dart';
import '../../../domain/repositories/student_repository.dart';

class SupabaseRegistrationRepository implements RegistrationRepository {
  SupabaseRegistrationRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'registrations';

  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  /// Only a real uuid is written to a uuid column; a seeded offline class id
  /// would fail the whole insert with 22P02.
  static String? _uuidOrNull(String? v) =>
      v != null && _uuid.hasMatch(v.toLowerCase()) ? v : null;

  static String? _dateOnly(DateTime? d) => d == null
      ? null
      : DateTime(d.year, d.month, d.day).toIso8601String().split('T').first;

  Future<String> _schoolId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Please sign in again.');
    final rows = await _client
        .from('profiles')
        .select('school_id')
        .eq('id', userId)
        .limit(1);
    if (rows.isEmpty) throw StateError('Your profile has no school.');
    return rows.first['school_id'] as String;
  }

  Registration _toEntity(Map<String, dynamic> r) => Registration(
    id: r['id'] as String,
    schoolId: r['school_id'] as String? ?? '',
    bFormCnic: r['b_form_cnic'] as String? ?? '',
    firstName: r['first_name'] as String? ?? '',
    lastName: r['last_name'] as String? ?? '',
    nationality: r['nationality'] as String?,
    gender: r['gender'] as String?,
    dateOfBirth: DateTime.tryParse(r['date_of_birth'] as String? ?? ''),
    email: r['email'] as String?,
    fatherName: r['father_name'] as String?,
    fatherCnic: r['father_cnic'] as String?,
    sectionId: r['section_id'] as String?,
    sectionName: r['section_name'] as String?,
    classId: r['class_id'] as String?,
    className: r['class_name'] as String?,
    address: r['address'] as String?,
    entryTestDate: DateTime.tryParse(r['entry_test_date'] as String? ?? ''),
    status: r['status'] as String? ?? RegistrationStatus.pending,
    rejectionReason: r['rejection_reason'] as String?,
    createdDate:
        DateTime.tryParse(r['created_at'] as String? ?? '') ?? DateTime.now(),
  );

  @override
  Future<List<Registration>> fetchRegistrations() async {
    final rows = await _client
        .from(_table)
        .select()
        .isFilter('deleted_at', null)
        .order('created_at', ascending: false);
    return rows.map(_toEntity).toList();
  }

  @override
  Future<void> submitRegistration(RegistrationInput input) async {
    await _client.from(_table).insert({
      'school_id': await _schoolId(),
      'b_form_cnic': input.bFormCnic,
      'first_name': input.firstName,
      'last_name': input.lastName,
      'nationality': input.nationality,
      'gender': input.gender,
      'date_of_birth': _dateOnly(input.dateOfBirth),
      'email': input.email,
      'father_name': input.fatherName,
      'father_cnic': input.fatherCnic,
      'section_id': _uuidOrNull(input.sectionId),
      'class_id': _uuidOrNull(input.classId),
      'address': input.address,
      'entry_test_date': _dateOnly(input.entryTestDate),
      'status': RegistrationStatus.pending,
    });
  }

  @override
  Future<void> approve(String id, StudentRepository students) async {
    final rows = await _client.from(_table).select().eq('id', id).limit(1);
    if (rows.isEmpty) throw StateError('That registration no longer exists.');
    final reg = _toEntity(rows.first);

    await students.addStudent(
      StudentInput(
        fullName: '${reg.firstName} ${reg.lastName}',
        firstName: reg.firstName,
        lastName: reg.lastName,
        bFormCnic: reg.bFormCnic,
        nationality: reg.nationality,
        email: reg.email,
        gender: reg.gender,
        dateOfBirth: reg.dateOfBirth,
        registrationNumber: reg.id.toUpperCase(),
        // Historic registrations created while the app used seeded ids (for
        // example `cls-6a`/`7b`) can still be present in the live queue.
        // `students.section_id` and `students.class_id` are UUID columns, so
        // never pass those display ids through to PostgreSQL.
        classId: _uuidOrNull(reg.classId),
        sectionId: _uuidOrNull(reg.sectionId),
        admissionDate: DateTime.now(),
        entryTestDate: reg.entryTestDate,
        entryTestResult: 'PASS',
        fatherName: reg.fatherName,
        fatherCnic: reg.fatherCnic,
      ),
    );
    await _setStatus(id, RegistrationStatus.approved);
  }

  @override
  Future<void> reject(String id, {String? reason}) =>
      _setStatus(id, RegistrationStatus.rejected, reason: reason);

  @override
  Future<void> reconsider(String id) =>
      _setStatus(id, RegistrationStatus.reconsider);

  @override
  Future<void> reopen(String id) =>
      _setStatus(id, RegistrationStatus.pending, reason: null, clear: true);

  Future<void> _setStatus(
    String id,
    String status, {
    String? reason,
    bool clear = false,
  }) async {
    await _client
        .from(_table)
        .update({
          'status': status,
          if (clear || reason != null) 'rejection_reason': reason,
        })
        .eq('id', id);
  }
}
