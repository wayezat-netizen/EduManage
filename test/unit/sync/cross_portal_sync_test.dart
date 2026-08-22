// Cover for the cross-portal sync pass: data one role writes has to reach the
// roles allowed to see it, scoping has to be decided on real relational data,
// and nothing may be invented where the school has entered nothing.

import 'package:edumanage/features/notices/domain/entities/notice.dart';
import 'package:edumanage/features/notices/presentation/controllers/notice_providers.dart';
import 'package:edumanage/features/students/domain/entities/student.dart';
import 'package:edumanage/features/teacher/data/repositories/mock/in_memory_teacher_remark_repository.dart';
import 'package:edumanage/features/teacher/domain/entities/teacher_remark.dart';
import 'package:edumanage/features/timetable/presentation/controllers/timetable_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

Notice _notice({
  String audience = 'students',
  String? targetClass,
  String? targetSection,
  String? targetStudentId,
  String? targetTeacherId,
}) => Notice(
  id: 'n1',
  schoolId: 's1',
  title: 'Notice',
  body: 'Body',
  publishedAt: DateTime(2026, 8, 1),
  audience: audience,
  targetClass: targetClass,
  targetSection: targetSection,
  targetStudentId: targetStudentId,
  targetTeacherId: targetTeacherId,
);

const _student = Student(
  id: 'std-01',
  fullName: 'Test Student',
  status: 'active',
  classId: 'cls-9a',
  className: '9-A',
  sectionId: 'sec-1',
  sectionName: 'Girls',
);

void main() {
  useHiveTestBoxes();

  group('monthly remarks reach the next reader', () {
    test('a saved remark is there for a repository built afterwards', () async {
      // A teacher writes; the admin screen and the student report card read.
      // The store used to be a per-session list, so only the tab that typed a
      // remark ever saw it.
      await InMemoryTeacherRemarkRepository().saveRemarks([
        const TeacherRemark(
          id: 'r1',
          studentId: 'std-01',
          studentName: 'Test Student',
          classId: 'cls-9a',
          className: '9-A',
          periodName: 'Term 1',
          remarks: 'Steady progress this term.',
          academicProgress: 'Good',
        ),
      ]);

      final reader = InMemoryTeacherRemarkRepository();
      final forClass = await reader.getRemarksForClass(
        classId: 'cls-9a',
        periodName: 'Term 1',
      );
      expect(forClass, hasLength(1));
      expect(forClass.single.remarks, 'Steady progress this term.');

      // The report card looks the student up without knowing their class.
      final own = await reader.getRemarkForStudent(
        studentId: 'std-01',
        periodName: 'Term 1',
      );
      expect(own?.academicProgress, 'Good');
    });

    test('saving one student does not wipe the rest of the class', () async {
      final repo = InMemoryTeacherRemarkRepository();
      TeacherRemark remark(String id, String studentId) => TeacherRemark(
        id: id,
        studentId: studentId,
        studentName: studentId,
        classId: 'cls-9a',
        className: '9-A',
        periodName: 'Term 1',
        remarks: 'note for $studentId',
      );
      await repo.saveRemarks([remark('r1', 'std-01'), remark('r2', 'std-02')]);
      await repo.saveRemarks([remark('r1', 'std-01')]);

      expect(
        await repo.getRemarksForClass(classId: 'cls-9a', periodName: 'Term 1'),
        hasLength(2),
      );
    });
  });

  group('student notice scoping', () {
    bool visible(Notice n, {Student? student = _student}) =>
        isNoticeVisibleToStudent(n, studentId: 'std-01', student: student);

    test('an untargeted student notice reaches every student', () {
      expect(visible(_notice()), isTrue);
    });

    test('a teachers-only notice never reaches a student', () {
      expect(visible(_notice(audience: 'teachers')), isFalse);
      expect(visible(_notice(targetTeacherId: 'staff-1')), isFalse);
    });

    test('a class-targeted notice reaches only that class', () {
      // This is the gap: class and section targets were ignored entirely, so a
      // notice addressed to 9-A went to the whole school.
      expect(visible(_notice(targetClass: '9-A')), isTrue);
      expect(visible(_notice(targetClass: 'cls-9a')), isTrue);
      expect(visible(_notice(targetClass: '10-B')), isFalse);
    });

    test('a section-targeted notice reaches only that section', () {
      expect(visible(_notice(targetSection: 'Girls')), isTrue);
      expect(visible(_notice(targetSection: 'Boys')), isFalse);
    });

    test('a personally-addressed notice reaches exactly that student', () {
      // Matching used to be done against the auth profile id, which never
      // equals the roster id — so these reached nobody at all.
      expect(visible(_notice(targetStudentId: 'std-01')), isTrue);
      expect(visible(_notice(targetStudentId: 'std-99')), isFalse);
    });

    test('a class-targeted notice is withheld from an unplaced student', () {
      // No class on file cannot be shown to be the targeted one.
      expect(
        visible(
          _notice(targetClass: '9-A'),
          student: const Student(
            id: 'std-01',
            fullName: 'Unplaced',
            status: 'active',
          ),
        ),
        isFalse,
      );
    });
  });

  test('the timetable starts with no class selected', () {
    // It used to default to the offline demo id `class-6a`, so any screen that
    // reached the timetable before resolving its own class silently showed
    // that one.
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(timetableClassProvider), '');
  });
}
