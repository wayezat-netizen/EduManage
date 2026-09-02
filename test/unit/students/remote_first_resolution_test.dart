// Which backend an admission actually lands in. The rule that matters: an
// EMPTY live roster is a real answer for a signed-in school user, so the first
// admission of a fresh school must not be written to the offline store.

import 'package:edumanage/features/students/data/repositories/remote_first_registration_repository.dart';
import 'package:edumanage/features/students/data/repositories/remote_first_student_repository.dart';
import 'package:edumanage/features/students/domain/entities/registration.dart';
import 'package:edumanage/features/students/domain/entities/student.dart';
import 'package:edumanage/features/students/domain/entities/student_enrollment_import.dart';
import 'package:edumanage/features/students/domain/repositories/registration_repository.dart';
import 'package:edumanage/features/students/domain/repositories/student_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeStudents implements StudentRepository {
  _FakeStudents(this.label, {this.throwsOnRead = false});

  final String label;
  final bool throwsOnRead;
  final added = <StudentInput>[];

  @override
  Future<List<Student>> getStudents() async {
    if (throwsOnRead) throw StateError('unreadable');
    return const [];
  }

  @override
  Future<void> addStudent(StudentInput input) async => added.add(input);

  @override
  Future<StudentEnrollmentImportResult> importEnrollment({
    required String campus,
    required List<StudentEnrollmentImportRow> rows,
  }) async => StudentEnrollmentImportResult(
    inserted: rows.length,
    skipped: 0,
    sectionCount: 0,
  );

  @override
  Future<void> deleteStudent(String id) async {}

  @override
  Future<void> setCredentials({required String id, String? username}) async {}

  @override
  Future<void> setLegacyHistory({
    required String id,
    required String note,
  }) async {}

  @override
  Future<void> setStatus({
    required String id,
    required String status,
    String? expulsionReason,
    String? freezeReason,
    int? graduationYear,
  }) async {}

  @override
  Future<void> updateStudent({
    required String id,
    required StudentInput input,
    required String status,
  }) async {}
}

class _FakeRegistrations implements RegistrationRepository {
  _FakeRegistrations({this.throwsOnRead = false});

  final bool throwsOnRead;
  final submitted = <RegistrationInput>[];

  @override
  Future<List<Registration>> fetchRegistrations() async {
    if (throwsOnRead) throw StateError('no such table');
    return const [];
  }

  @override
  Future<void> submitRegistration(RegistrationInput input) async =>
      submitted.add(input);

  @override
  Future<void> approve(String id, StudentRepository students) async {}

  @override
  Future<void> reconsider(String id) async {}

  @override
  Future<void> reject(String id, {String? reason}) async {}

  @override
  Future<void> reopen(String id) async {}
}

final _input = const StudentInput(fullName: 'New Student');
const _reg = RegistrationInput(
  bFormCnic: '1',
  firstName: 'New',
  lastName: 'Applicant',
);

void main() {
  group('roster backend', () {
    test('an empty live roster still takes the write when signed in', () async {
      final remote = _FakeStudents('remote');
      final offline = _FakeStudents('offline');
      final repo = RemoteFirstStudentRepository(
        remote,
        offline,
        isSignedIn: () => true,
      );

      await repo.addStudent(_input);
      expect(remote.added, hasLength(1));
      expect(offline.added, isEmpty);
      expect(await repo.isRemote, isTrue);
    });

    test('a signed-out session stays offline', () async {
      final remote = _FakeStudents('remote');
      final offline = _FakeStudents('offline');
      final repo = RemoteFirstStudentRepository(
        remote,
        offline,
        isSignedIn: () => false,
      );

      await repo.addStudent(_input);
      expect(offline.added, hasLength(1));
      expect(remote.added, isEmpty);
    });

    test('an unreadable database falls back rather than losing the write',
        () async {
      final remote = _FakeStudents('remote', throwsOnRead: true);
      final offline = _FakeStudents('offline');
      final repo = RemoteFirstStudentRepository(
        remote,
        offline,
        isSignedIn: () => true,
      );

      await repo.addStudent(_input);
      expect(offline.added, hasLength(1));
    });
  });

  group('registration queue backend', () {
    test('a signed-in user submits to the database', () async {
      final remote = _FakeRegistrations();
      final offline = _FakeRegistrations();
      final repo = RemoteFirstRegistrationRepository(
        remote,
        offline,
        isSignedIn: () => true,
      );

      await repo.submitRegistration(_reg);
      expect(remote.submitted, hasLength(1));
      expect(offline.submitted, isEmpty);
    });

    test('a missing registrations table falls back to the offline queue',
        () async {
      final remote = _FakeRegistrations(throwsOnRead: true);
      final offline = _FakeRegistrations();
      final repo = RemoteFirstRegistrationRepository(
        remote,
        offline,
        isSignedIn: () => true,
      );

      await repo.submitRegistration(_reg);
      expect(offline.submitted, hasLength(1));
      expect(remote.submitted, isEmpty);
    });

    test('signed out never reaches the database', () async {
      final remote = _FakeRegistrations();
      final offline = _FakeRegistrations();
      final repo = RemoteFirstRegistrationRepository(
        remote,
        offline,
        isSignedIn: () => false,
      );

      await repo.submitRegistration(_reg);
      expect(offline.submitted, hasLength(1));
      expect(remote.submitted, isEmpty);
    });
  });

  group('re-resolution across sessions', () {
    test('signing in after a signed-out read moves writes to the database',
        () async {
      final remote = _FakeStudents('remote');
      final offline = _FakeStudents('offline');
      String? session;
      final repo = RemoteFirstStudentRepository(
        remote,
        offline,
        isSignedIn: () => session != null,
        sessionKey: () => session,
      );

      // Read while signed out — this used to pin the repository to the offline
      // store for the rest of the run.
      await repo.getStudents();
      expect(await repo.isRemote, isFalse);

      session = 'user-1';
      await repo.addStudent(_input);
      expect(remote.added, hasLength(1));
      expect(offline.added, isEmpty);
      expect(await repo.isRemote, isTrue);
    });

    test('the registration queue re-resolves when the session appears',
        () async {
      final remote = _FakeRegistrations();
      final offline = _FakeRegistrations();
      String? session;
      final repo = RemoteFirstRegistrationRepository(
        remote,
        offline,
        isSignedIn: () => session != null,
        sessionKey: () => session,
      );

      await repo.fetchRegistrations();
      session = 'user-1';
      await repo.submitRegistration(_reg);
      expect(remote.submitted, hasLength(1));
      expect(offline.submitted, isEmpty);
    });

    test('signing out sends writes back to the offline store', () async {
      final remote = _FakeStudents('remote');
      final offline = _FakeStudents('offline');
      String? session = 'user-1';
      final repo = RemoteFirstStudentRepository(
        remote,
        offline,
        isSignedIn: () => session != null,
        sessionKey: () => session,
      );

      await repo.addStudent(_input);
      expect(remote.added, hasLength(1));

      session = null;
      await repo.addStudent(_input);
      expect(offline.added, hasLength(1));
      expect(remote.added, hasLength(1));
    });
  });
}
