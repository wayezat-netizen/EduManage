import 'package:edumanage/features/teacher/data/repositories/mock/in_memory_teacher_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InMemoryTeacherRepository', () {
    test('dashboard summary derives students count from its classes', () async {
      final repo = InMemoryTeacherRepository();
      final s = (await repo.dashboard(staffId: 'staff-1')).getOrElse(
        (f) => throw StateError(f.message),
      );

      expect(s.classes, isNotEmpty);
      expect(s.classesCount, s.classes.length);
      // studentsCount is the sum of each class's studentCount.
      final expected =
          s.classes.fold<int>(0, (sum, c) => sum + c.studentCount);
      expect(s.studentsCount, expected);
      expect(s.todayAttendancePct, inInclusiveRange(0, 1));
    });
  });
}
