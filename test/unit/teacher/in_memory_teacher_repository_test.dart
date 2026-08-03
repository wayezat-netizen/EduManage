import 'package:edumanage/features/teacher/data/repositories/mock/in_memory_teacher_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InMemoryTeacherRepository', () {
    test('dashboard summary derives students count from its classes', () async {
      final repo = InMemoryTeacherRepository();
      // staff-4 is the seeded teacher assigned to a real roster class
      // (`g-ece-1`). staff-1..3 carry the 'class-teacher' placeholder
      // assignment, which by design resolves to no class.
      final s = (await repo.dashboard(staffId: 'staff-4')).getOrElse(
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
