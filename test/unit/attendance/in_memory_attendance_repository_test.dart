import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/attendance/data/repositories/mock/in_memory_attendance_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

void main() {
  // Marked attendance is now persisted to a Hive box, so the repository needs
  // open boxes. Each case gets a clean set — saves must not leak between them.
  useHiveTestBoxes();

  group('InMemoryAttendanceRepository', () {
    test('teacherClasses returns the seeded classes', () async {
      final repo = InMemoryAttendanceRepository();
      final classes = (await repo.teacherClasses()).getOrElse((_) => []);
      expect(classes, isNotEmpty);
      expect(classes.first.studentCount, greaterThan(0));
    });

    test('rosterForClass defaults every student to present', () async {
      final repo = InMemoryAttendanceRepository();
      final roster = (await repo.rosterForClass(
        classId: 'g-class-6',
        date: DateTime(2026, 7, 8),
      )).getOrElse((_) => []);

      expect(roster, isNotEmpty);
      expect(
        roster.every((s) => s.status == AttendanceStatus.present),
        isTrue,
      );
    });

    test('rosterForClass on an unknown class returns a Failure', () async {
      final repo = InMemoryAttendanceRepository();
      final result =
          await repo.rosterForClass(classId: 'nope', date: DateTime(2026, 7, 8));
      expect(result.isLeft(), isTrue);
    });

    test('saved marks are read back for the same class + date', () async {
      final repo = InMemoryAttendanceRepository();
      final date = DateTime(2026, 7, 8);
      final roster = (await repo.rosterForClass(classId: 'g-class-6', date: date))
          .getOrElse((_) => []);

      final edited = [
        roster.first.copyWith(status: AttendanceStatus.absent),
        ...roster.skip(1),
      ];

      final saved = await repo.saveAttendance(
        classId: 'g-class-6',
        date: date,
        entries: edited,
      );
      expect(saved.isRight(), isTrue);

      final reloaded =
          (await repo.rosterForClass(classId: 'g-class-6', date: date))
              .getOrElse((_) => []);
      expect(reloaded.first.status, AttendanceStatus.absent);
    });

    test('a different date is unaffected by a save (keyed by class+date)',
        () async {
      final repo = InMemoryAttendanceRepository();
      final d1 = DateTime(2026, 7, 8);
      final d2 = DateTime(2026, 7, 9);
      final roster = (await repo.rosterForClass(classId: 'g-class-6', date: d1))
          .getOrElse((_) => []);

      await repo.saveAttendance(
        classId: 'g-class-6',
        date: d1,
        entries: [roster.first.copyWith(status: AttendanceStatus.leave)],
      );

      final other = (await repo.rosterForClass(classId: 'g-class-6', date: d2))
          .getOrElse((_) => []);
      expect(other.first.status, AttendanceStatus.present);
    });

    test('saveAttendance rejects an invalid status', () async {
      final repo = InMemoryAttendanceRepository();
      final roster = (await repo.rosterForClass(
        classId: 'g-class-6',
        date: DateTime(2026, 7, 8),
      )).getOrElse((_) => []);

      final result = await repo.saveAttendance(
        classId: 'g-class-6',
        date: DateTime(2026, 7, 8),
        entries: [roster.first.copyWith(status: 'holiday')],
      );
      expect(result.isLeft(), isTrue);
    });
  });
}
