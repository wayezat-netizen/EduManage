/// Guards the two defects that made persisted data disappear across restarts:
/// id counters that restarted from a constant, and a re-seed guard that cleared
/// the whole student box when ordinary admin actions changed its contents.
library;

import 'package:edumanage/core/persistence/id_sequence.dart';
import 'package:edumanage/features/students/data/repositories/mock/mock_student_repository.dart';
import 'package:edumanage/features/students/domain/repositories/student_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

StudentInput _input(String name) => StudentInput(
  fullName: name,
  firstName: name.split(' ').first,
  lastName: name.split(' ').last,
  gender: 'Female',
  dateOfBirth: DateTime(2012, 3, 4),
  rollNumber: 'R-900',
  registrationNumber: 'REG-900',
  classId: 'class-9a',
  sectionId: 'sec-board',
  fatherName: 'Father',
  guardianPhone: '0300-0000000',
);

void main() {
  group('highestSequence', () {
    test('returns the floor when nothing matches the prefix', () {
      expect(highestSequence(const ['other-5'], 'std-', floor: 100), 100);
    });

    test('returns the largest matching suffix above the floor', () {
      expect(
        highestSequence(const ['std-101', 'std-104', 'std-102'], 'std-',
            floor: 100),
        104,
      );
    });

    test('ignores ids that share the prefix but have a non-numeric tail', () {
      expect(
        highestSequence(const ['trf-out-7', 'trf-3'], 'trf-', floor: 0),
        3,
      );
    });

    test('highestSequenceAcross clears every prefix sharing one counter', () {
      expect(
        highestSequenceAcross(
          const ['trf-in-4', 'trf-out-9'],
          const ['trf-in-', 'trf-out-'],
        ),
        9,
      );
    });

    test('highestTrailingSequence reads the last segment', () {
      expect(
        highestTrailingSequence(
          const ['exam-class-9a-140', 'exam-class-9a-mid'],
          floor: 100,
        ),
        140,
      );
    });
  });

  group('MockStudentRepository durability', () {
    useHiveTestBoxes();

    test('a restart does not re-mint an id that is already stored', () async {
      final first = MockStudentRepository();
      await first.addStudent(_input('Amna Riaz'));
      final idBefore =
          (await first.getStudents()).firstWhere((s) => s.fullName == 'Amna Riaz').id;

      // Same box, fresh repository — exactly what relaunching the app does.
      final second = MockStudentRepository();
      await second.addStudent(_input('Bilal Khan'));
      final students = await second.getStudents();

      final amna = students.where((s) => s.fullName == 'Amna Riaz');
      final bilal = students.where((s) => s.fullName == 'Bilal Khan');
      expect(amna, hasLength(1), reason: 'the first student must survive');
      expect(bilal, hasLength(1));
      expect(
        bilal.first.id,
        isNot(idBefore),
        reason: 'a reused id would overwrite the earlier student in the box',
      );
    });

    test('deleting a seeded demo student does not wipe admin-entered data',
        () async {
      final first = MockStudentRepository();
      await first.addStudent(_input('Sana Tariq'));
      // Deleting a demo login used to flip the content-sniffing re-seed guard.
      await first.deleteStudent('demo-student');

      final afterRestart = await MockStudentRepository().getStudents();
      expect(
        afterRestart.where((s) => s.fullName == 'Sana Tariq'),
        hasLength(1),
        reason: 'the admin-entered student must survive the next launch',
      );
    });
  });
}
