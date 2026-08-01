import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/teachers/data/repositories/mock/in_memory_staff_repository.dart';
import 'package:edumanage/features/teachers/domain/entities/staff.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // The staff repository persists through SharedPreferences, which needs the
  // binding up and a backing store installed. Each test starts from an empty
  // store so it sees the seed, not a previous test's writes.
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('InMemoryStaffRepository', () {
    test('seeds staff with extensible posts and a separate admin privilege',
        () async {
      final repo = InMemoryStaffRepository();
      final staff = (await repo.fetchStaff()).getOrElse(
        (f) => throw StateError(f.message),
      );

      expect(staff, isNotEmpty);
      // `post` is not limited to a fixed set of role types (plan §2).
      expect(staff.map((s) => s.post).toSet().length, greaterThan(1));
      // Privilege is an axis separate from post.
      expect(staff.any((s) => s.hasAdminPrivilege), isTrue);
      expect(staff.any((s) => !s.hasAdminPrivilege), isTrue);
    });

    test('addStaff assigns an id and prepends the record', () async {
      final repo = InMemoryStaffRepository();
      final created = (await repo.addStaff(
        const Staff(
          id: 'new',
          schoolId: 'demo-school',
          fullName: 'New Person',
          post: 'HOD',
        ),
      ))
          .getOrElse((f) => throw StateError(f.message));

      expect(created.id, isNot('new'));
      final list = (await repo.fetchStaff()).getOrElse((f) => throw f);
      expect(list.first.fullName, 'New Person');
    });

    test('setStatus flips employment status', () async {
      final repo = InMemoryStaffRepository();
      final first = (await repo.fetchStaff()).getOrElse((f) => throw f).first;

      final updated = (await repo.setStatus(
        staffId: first.id,
        status: StaffStatus.left,
      ))
          .getOrElse((f) => throw StateError(f.message));

      expect(updated.status, StaffStatus.left);
      expect(updated.isActive, isFalse);
    });

    test('addAssignment rejects a duplicate subject+class for a teacher',
        () async {
      final repo = InMemoryStaffRepository();
      final first = await repo.addAssignment(
        staffId: 'staff-3',
        subjectId: 'subj-math',
        classId: 'cls-8a',
      );
      expect(first.isRight(), isTrue);

      final duplicate = await repo.addAssignment(
        staffId: 'staff-3',
        subjectId: 'subj-math',
        classId: 'cls-8a',
      );
      expect(duplicate.isLeft(), isTrue);
    });
  });
}
