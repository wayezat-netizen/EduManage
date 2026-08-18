/// Phase-1 in-memory [RegistrationRepository]. Seeds a few pending (and one
/// rejected) registrations so the Admission queue is demoable. Approving a
/// registration derives a [StudentInput] and adds it through the injected
/// student repository — the same instance the Students section reads, so a
/// newly-admitted student shows up immediately.
library;

import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/id_sequence.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../domain/entities/registration.dart';
import '../../../domain/repositories/registration_repository.dart';
import '../../../domain/repositories/student_repository.dart';
import '../../persistence/student_json.dart';

List<Registration> _seed() {
  final now = DateTime(2026, 6);
  return [
    Registration(
      id: 'reg-01',
      schoolId: 'demo-school',
      bFormCnic: '35201-1234567-1',
      firstName: 'Bilal',
      lastName: 'Ahmed',
      nationality: 'Pakistani',
      gender: 'Male',
      dateOfBirth: DateTime(2014, 3, 12),
      fatherName: 'Mr. Ahmed',
      sectionId: 'sec-junior',
      sectionName: 'Junior',
      classId: 'cls-6a',
      className: 'Middle 6 - A',
      entryTestDate: DateTime(2026, 6, 20),
      status: RegistrationStatus.pending,
      createdDate: now,
    ),
    Registration(
      id: 'reg-02',
      schoolId: 'demo-school',
      bFormCnic: '35201-7654321-2',
      firstName: 'Fatima',
      lastName: 'Noor',
      nationality: 'Pakistani',
      gender: 'Female',
      dateOfBirth: DateTime(2013, 9, 5),
      fatherName: 'Mr. Noor',
      sectionId: 'sec-middle',
      sectionName: 'Middle',
      classId: 'cls-8a',
      className: 'Middle 8 - A',
      entryTestDate: DateTime(2026, 6, 22),
      status: RegistrationStatus.pending,
      createdDate: now,
    ),
    Registration(
      id: 'reg-03',
      schoolId: 'demo-school',
      bFormCnic: '35201-1112223-3',
      firstName: 'Usman',
      lastName: 'Tariq',
      nationality: 'Pakistani',
      gender: 'Male',
      fatherName: 'Mr. Tariq',
      sectionId: 'sec-junior',
      sectionName: 'Junior',
      classId: 'cls-7b',
      className: 'Middle 7 - B',
      entryTestDate: DateTime(2026, 6, 18),
      status: RegistrationStatus.rejected,
      rejectionReason: 'Entry test not cleared',
      createdDate: now,
    ),
  ];
}

class MockRegistrationRepository implements RegistrationRepository {
  MockRegistrationRepository()
    : _store = JsonBoxStore<Registration>(
        HiveBoxes.registrations,
        encode: registrationToJson,
        decode: registrationFromJson,
        idOf: (r) => r.id,
      ) {
    if (_store.isEmpty) {
      _registrations = _seed();
      _store.putAll(_registrations);
    } else {
      _registrations = _store.readAll();
    }
    // Resume past the ids already on disk — see [highestSequence].
    _seq = highestSequence(
      _registrations.map((r) => r.id),
      'reg-',
      floor: 100,
    );
  }

  final JsonBoxStore<Registration> _store;
  late final List<Registration> _registrations;
  late int _seq;

  @override
  Future<List<Registration>> fetchRegistrations() async =>
      List.unmodifiable(_registrations);

  @override
  Future<void> submitRegistration(RegistrationInput input) async {
    final reg = Registration(
      id: 'reg-${++_seq}',
      schoolId: 'demo-school',
      bFormCnic: input.bFormCnic,
      firstName: input.firstName,
      lastName: input.lastName,
      nationality: input.nationality,
      gender: input.gender,
      dateOfBirth: input.dateOfBirth,
      email: input.email,
      fatherName: input.fatherName,
      fatherCnic: input.fatherCnic,
      sectionId: input.sectionId,
      classId: input.classId,
      address: input.address,
      entryTestDate: input.entryTestDate,
      status: RegistrationStatus.pending,
      createdDate: DateTime.now(),
    );
    _registrations.add(reg);
    await _store.put(reg);
  }

  @override
  Future<void> approve(String id, StudentRepository students) async {
    final i = _registrations.indexWhere((r) => r.id == id);
    if (i == -1) return;
    final r = _registrations[i];
    await students.addStudent(
      StudentInput(
        fullName: '${r.firstName} ${r.lastName}',
        firstName: r.firstName,
        lastName: r.lastName,
        bFormCnic: r.bFormCnic,
        nationality: r.nationality,
        email: r.email,
        gender: r.gender,
        dateOfBirth: r.dateOfBirth,
        registrationNumber: r.id.toUpperCase(),
        classId: r.classId,
        sectionId: r.sectionId,
        admissionDate: DateTime.now(),
        entryTestDate: r.entryTestDate,
        entryTestResult: 'PASS',
        fatherName: r.fatherName,
        fatherCnic: r.fatherCnic,
      ),
    );
    _registrations[i] = r.copyWith(status: RegistrationStatus.approved);
    await _store.put(_registrations[i]);
  }

  @override
  Future<void> reject(String id, {String? reason}) =>
      _update(id, RegistrationStatus.rejected, reason: reason);

  @override
  Future<void> reconsider(String id) =>
      _update(id, RegistrationStatus.reconsider);

  @override
  Future<void> reopen(String id) =>
      _update(id, RegistrationStatus.pending, reason: null, clearReason: true);

  Future<void> _update(
    String id,
    String status, {
    String? reason,
    bool clearReason = false,
  }) async {
    final i = _registrations.indexWhere((r) => r.id == id);
    if (i == -1) return;
    _registrations[i] = _registrations[i].copyWith(
      status: status,
      rejectionReason: clearReason
          ? null
          : (reason ?? _registrations[i].rejectionReason),
    );
    await _store.put(_registrations[i]);
  }
}
