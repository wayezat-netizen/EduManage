import 'package:edumanage/features/attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import 'package:edumanage/features/students/data/repositories/mock/mock_student_data.dart';
import 'package:edumanage/features/students/data/repositories/mock/mock_student_repository.dart';
import 'package:edumanage/features/students/domain/repositories/student_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

void main() {
  // The repositories under test are Hive-backed, so the boxes must be open.
  useHiveTestBoxes();

  group('MockStudentRepository', () {
    test('lists enrolled roster students plus the exited ones', () async {
      final repo = MockStudentRepository();
      final all = await repo.getStudents();

      final rosterCount = roster
          .seedRosters()
          .values
          .fold<int>(0, (sum, list) => sum + list.length);
      final active =
          all.where((s) => s.status == StudentStatus.active).length;
      expect(active, rosterCount); // every enrolled student
      expect(all.length, greaterThan(rosterCount)); // + exited history
    });

    test('addStudent derives class/section names and defaults to active',
        () async {
      final repo = MockStudentRepository();
      final before = (await repo.getStudents()).length;
      await repo.addStudent(
        const StudentInput(
          fullName: 'New Student',
          rollNumber: 'X-1',
          classId: 'g-class-6',
          sectionId: 'sec-girls-middle',
        ),
      );
      final all = await repo.getStudents();
      expect(all.length, before + 1);
      final added = all.firstWhere((s) => s.fullName == 'New Student');
      // Names are derived from the shared roster / section seed, not stored.
      expect(added.className, 'Class 6 (Girls)');
      expect(added.sectionName, 'Girls Campus - Middle');
      expect(added.status, StudentStatus.active);
    });

    test('setStatus changes status and captures metadata', () async {
      final repo = MockStudentRepository();
      final target = (await repo.getStudents())
          .firstWhere((s) => s.status == StudentStatus.active);
      await repo.setStatus(
        id: target.id,
        status: StudentStatus.graduated,
        graduationYear: 2026,
      );
      final reloaded =
          (await repo.getStudents()).firstWhere((s) => s.id == target.id);
      expect(reloaded.status, StudentStatus.graduated);
      expect(reloaded.graduationYear, 2026);
    });

    test('setStatus expel records the reason, reopen clears it', () async {
      final repo = MockStudentRepository();
      final target = (await repo.getStudents())
          .firstWhere((s) => s.status == StudentStatus.active);
      await repo.setStatus(
        id: target.id,
        status: StudentStatus.expelled,
        expulsionReason: 'FEE DEFAULTER',
      );
      var reloaded =
          (await repo.getStudents()).firstWhere((s) => s.id == target.id);
      expect(reloaded.expulsionReason, 'FEE DEFAULTER');

      await repo.setStatus(id: target.id, status: StudentStatus.active);
      reloaded =
          (await repo.getStudents()).firstWhere((s) => s.id == target.id);
      expect(reloaded.status, StudentStatus.active);
      expect(reloaded.expulsionReason, isNull);
    });

    test('deleteStudent removes the record', () async {
      final repo = MockStudentRepository();
      final target = (await repo.getStudents()).first;
      await repo.deleteStudent(target.id);
      final all = await repo.getStudents();
      expect(all.any((s) => s.id == target.id), isFalse);
    });
  });

  group('students ↔ shared roster consistency', () {
    test('every enrolled student matches the roster (id, name, class)', () {
      final rosterName = <String, String>{};
      final rosterClass = <String, String>{};
      final classNames = {for (final c in roster.seedClasses) c.id: c.name};
      roster.seedRosters().forEach((classId, rows) {
        for (final r in rows) {
          rosterName[r.studentId] = r.studentName;
          rosterClass[r.studentId] = classNames[classId]!;
        }
      });

      for (final s in seedStudents()
          .where((s) => s.status == StudentStatus.active)) {
        expect(rosterName[s.id], s.fullName, reason: s.id);
        expect(rosterClass[s.id], s.className, reason: s.id);
      }
    });

    test('each status view has at least one student', () {
      final all = seedStudents();
      for (final status in [
        StudentStatus.rejected,
        StudentStatus.expelled,
        StudentStatus.graduated,
        StudentStatus.frozen,
      ]) {
        expect(all.any((s) => s.status == status), isTrue, reason: status);
      }
    });
  });
}
