// Unit tests for the two-stage admission pipeline + branch transfers
// (audit §B.2). Approving a registration must create a student; rejecting +
// re-opening must round-trip; finalising an incoming transfer must enrol.

import 'package:edumanage/features/students/data/repositories/mock/mock_registration_repository.dart';
import 'package:edumanage/features/students/data/repositories/mock/mock_student_repository.dart';
import 'package:edumanage/features/students/data/repositories/mock/mock_transfer_repository.dart';
import 'package:edumanage/features/students/domain/entities/registration.dart';
import 'package:edumanage/features/students/domain/entities/student_transfer.dart';
import 'package:edumanage/features/students/domain/repositories/registration_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

void main() {
  // The repositories under test are Hive-backed, so the boxes must be open.
  useHiveTestBoxes();
  _pipelineRoundTrip();

  group('admission pipeline', () {
    test('submitRegistration adds a pending row', () async {
      final repo = MockRegistrationRepository();
      final before = (await repo.fetchRegistrations()).length;
      await repo.submitRegistration(
        const RegistrationInput(
          bFormCnic: '11111-2222222-3',
          firstName: 'Test',
          lastName: 'Applicant',
          classId: 'g-class-6',
          sectionId: 'sec-junior',
        ),
      );
      final all = await repo.fetchRegistrations();
      expect(all.length, before + 1);
      expect(all.last.status, RegistrationStatus.pending);
    });

    test('approve creates a student and marks the registration approved',
        () async {
      final regs = MockRegistrationRepository();
      final students = MockStudentRepository();
      final before = (await students.getStudents()).length;
      final pending = (await regs.fetchRegistrations())
          .firstWhere((r) => r.status == RegistrationStatus.pending);

      await regs.approve(pending.id, students);

      final after = await students.getStudents();
      expect(after.length, before + 1);
      expect(
        after.any((s) => s.fullName == '${pending.firstName} ${pending.lastName}'),
        isTrue,
      );
      final reg = (await regs.fetchRegistrations())
          .firstWhere((r) => r.id == pending.id);
      expect(reg.status, RegistrationStatus.approved);
    });

    test('reject then reopen returns to pending', () async {
      final regs = MockRegistrationRepository();
      final pending = (await regs.fetchRegistrations())
          .firstWhere((r) => r.status == RegistrationStatus.pending);

      await regs.reject(pending.id, reason: 'test');
      expect(
        (await regs.fetchRegistrations())
            .firstWhere((r) => r.id == pending.id)
            .status,
        RegistrationStatus.rejected,
      );

      await regs.reopen(pending.id);
      final reopened = (await regs.fetchRegistrations())
          .firstWhere((r) => r.id == pending.id);
      expect(reopened.status, RegistrationStatus.pending);
      expect(reopened.rejectionReason, isNull);
    });
  });

  group('branch transfers', () {
    test('finalizeIncoming enrols the student and marks it finalised',
        () async {
      final transfers = MockTransferRepository();
      final students = MockStudentRepository();
      final before = (await students.getStudents()).length;
      // The store no longer ships two invented transfers, so the incoming one
      // is recorded here — the same way the Transferred In screen records it.
      await transfers.addIncoming(
        studentName: 'Test Inbound',
        branchName: 'City Campus',
        transferDate: DateTime(2026, 5, 10),
        className: 'Middle 7 - B',
      );
      final pending = (await transfers.fetchTransfers()).firstWhere(
        (t) => t.direction == TransferDirection.inbound && !t.finalized,
      );

      await transfers.finalizeIncoming(pending.id, students);

      expect((await students.getStudents()).length, before + 1);
      final t = (await transfers.fetchTransfers())
          .firstWhere((t) => t.id == pending.id);
      expect(t.finalized, isTrue);
    });

    test('transferOut records an outbound row', () async {
      final transfers = MockTransferRepository();
      final before = (await transfers.fetchTransfers())
          .where((t) => t.direction == TransferDirection.outbound)
          .length;
      await transfers.transferOut(
        studentId: 'std-01',
        studentName: 'Ayaan Khan',
        branchName: 'West Campus',
        transferDate: DateTime(2026, 7, 1),
      );
      final after = (await transfers.fetchTransfers())
          .where((t) => t.direction == TransferDirection.outbound)
          .length;
      expect(after, before + 1);
    });
  });
}

/// End to end on the offline path: submit → the queue holds it pending →
/// approve → the roster holds the student and the applicant reads approved.
void _pipelineRoundTrip() {
  test('a submitted registration survives to an approved student', () async {
    final regs = MockRegistrationRepository();
    final students = MockStudentRepository();
    final before = (await students.getStudents()).length;

    await regs.submitRegistration(
      const RegistrationInput(
        bFormCnic: '42101-1111111-1',
        firstName: 'Nayab',
        lastName: 'Iqbal',
        classId: 'g-class-1',
        sectionId: 'sec-junior',
      ),
    );
    final submitted = (await regs.fetchRegistrations()).last;
    expect(submitted.status, RegistrationStatus.pending);
    expect(submitted.firstName, 'Nayab');

    await regs.approve(submitted.id, students);

    final roster = await students.getStudents();
    expect(roster.length, before + 1);
    final created = roster.firstWhere((s) => s.fullName == 'Nayab Iqbal');
    expect(created.classId, 'g-class-1');
    expect(created.registrationNumber, submitted.id.toUpperCase());
    expect(
      (await regs.fetchRegistrations())
          .firstWhere((r) => r.id == submitted.id)
          .status,
      RegistrationStatus.approved,
    );
  });
}
