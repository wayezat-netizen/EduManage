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
    test('seeds a roster of teachers, none holding admin access', () async {
      final repo = InMemoryStaffRepository();
      final staff = (await repo.fetchStaff()).getOrElse(
        (f) => throw StateError(f.message),
      );

      expect(staff, isNotEmpty);
      expect(staff.map((s) => s.post).toSet(), equals({'TEACHER'}));
      // Administrator access is granted explicitly, never seeded — the
      // Administrator page starts from an empty "by privilege" list.
      expect(staff.any((s) => s.hasAdminPrivilege), isFalse);
    });

    // `post` is an open text field and `privilege` is a separate axis from it
    // (plan §2) — proven by round-tripping a job title the app never offers in
    // a picker, alongside an admin grant on an ordinary teacher.
    test('post is open text and privilege is an independent axis', () async {
      final repo = InMemoryStaffRepository();
      await repo.addStaff(
        const Staff(
          id: 'new-1',
          schoolId: 'demo-school',
          fullName: 'Rukhsana Bibi',
          post: 'Lab Attendant',
        ),
      );
      await repo.addStaff(
        const Staff(
          id: 'new-2',
          schoolId: 'demo-school',
          fullName: 'Nadia Aslam',
          post: 'TEACHER',
          privilege: StaffPrivilege.vicePrincipal,
        ),
      );

      final staff = (await repo.fetchStaff()).getOrElse((f) => throw f);
      final attendant = staff.firstWhere((s) => s.post == 'Lab Attendant');
      expect(attendant.hasAdminPrivilege, isFalse);

      final vp = staff.firstWhere((s) => s.fullName == 'Nadia Aslam');
      expect(vp.post, 'TEACHER'); // same job title as everyone else…
      expect(vp.hasAdminPrivilege, isTrue); // …but portal access differs.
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
