// Unit tests for the Examination curriculum-specific structures (audit
// §B.3/§B.8): term gating source, board group registry (incl. the group-change
// mark-deletion signal), Cambridge enrollment de-dup, and subject catalog.
//
// These stores are Hive-backed now, so what an admin creates survives a
// refresh. They also start empty: the board repository used to ship three
// invented groups and the junior repository awarded a merit point to a seeded
// pupil, so the tests below create the records they need instead of leaning on
// records nobody entered.

import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/exams/data/repositories/mock/in_memory_exam_extras.dart';
import 'package:edumanage/features/exams/domain/entities/board.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

void main() {
  useHiveTestBoxes();

  /// Creates [count] board groups and returns them, since none exist until a
  /// school defines its own.
  Future<List<BoardGroup>> seedGroups(
    InMemoryBoardRepository repo,
    int count,
  ) async {
    for (var i = 0; i < count; i++) {
      await repo.addGroup(
        name: 'Group ${i + 1}',
        groupType: BoardGroupType.values[i % BoardGroupType.values.length],
        classType: BoardClassType.values.first,
      );
    }
    return repo.fetchGroups();
  }

  test('academic calendar seeds a current year + terms (the gate source)',
      () async {
    final repo = InMemoryAcademicCalendarRepository();
    final years = await repo.fetchYears();
    final terms = await repo.fetchTerms();
    expect(years.any((y) => y.current), isTrue);
    expect(terms, isNotEmpty);
  });

  test('subject catalog lists + adds per curriculum', () async {
    final repo = InMemorySubjectCatalogRepository();
    final before = (await repo.fetchSubjects(CurriculumType.board)).length;
    await repo.addSubject(curriculumType: CurriculumType.board, name: 'Statistics');
    final after = await repo.fetchSubjects(CurriculumType.board);
    expect(after.length, before + 1);
    expect(after.any((s) => s.subjectName == 'Statistics'), isTrue);
  });

  group('board groups', () {
    test('start empty — a school defines its own', () async {
      expect(await InMemoryBoardRepository().fetchGroups(), isEmpty);
    });

    test('a created group is still there for the next reader', () async {
      await seedGroups(InMemoryBoardRepository(), 1);
      // A second instance reads the same durable store, which is what a
      // refresh (or another screen) does.
      final groups = await InMemoryBoardRepository().fetchGroups();
      expect(groups, hasLength(1));
      expect(groups.first.name, 'Group 1');
    });
  });

  group('board registry', () {
    test('registering into a NEW group does not signal mark deletion',
        () async {
      final repo = InMemoryBoardRepository();
      final groups = await seedGroups(repo, 1);
      var deleted = false;
      await repo.registerStudent(
        studentId: 'std-11',
        studentName: 'Test Board',
        boardGroupId: groups.first.id,
        academicYearId: 'ay-2025-26',
        onGroupChanged: () => deleted = true,
      );
      expect(deleted, isFalse);
      expect((await repo.fetchRegistry()).length, 1);
    });

    test('re-registering into a DIFFERENT group signals mark deletion',
        () async {
      final repo = InMemoryBoardRepository();
      final groups = await seedGroups(repo, 2);
      await repo.registerStudent(
        studentId: 'std-11',
        studentName: 'Test Board',
        boardGroupId: groups[0].id,
        academicYearId: 'ay-2025-26',
      );
      var deleted = false;
      await repo.registerStudent(
        studentId: 'std-11',
        studentName: 'Test Board',
        boardGroupId: groups[1].id,
        academicYearId: 'ay-2025-26',
        onGroupChanged: () => deleted = true,
      );
      expect(deleted, isTrue);
      // Still one registry row for that student+year (updated, not duplicated).
      expect((await repo.fetchRegistry()).length, 1);
    });

    test('toggleLock flips the locked flag', () async {
      final repo = InMemoryBoardRepository();
      final g = (await seedGroups(repo, 1)).first;
      expect(g.locked, isFalse);
      await repo.toggleLock(g.id);
      expect((await repo.fetchGroups()).first.locked, isTrue);
    });
  });

  test('cambridge enrollment de-duplicates same student+subject+year',
      () async {
    final repo = InMemoryCambridgeRepository();
    Future<void> enroll() => repo.enroll(
          studentId: 'std-17',
          studentName: 'Test Cam',
          subjectId: 'math',
          subjectName: 'Mathematics',
          classType: 'O/A Level',
          academicYearId: 'ay-2025-26',
        );
    await enroll();
    await enroll();
    expect((await repo.fetchEnrollments()).length, 1);
  });

  group('junior enrichment', () {
    test('starts with no points and no syllabus of its own', () async {
      final repo = InMemoryJuniorEnrichmentRepository();
      expect(await repo.fetchPoints(), isEmpty);
      expect(await repo.fetchSyllabus(), isEmpty);
    });

    test('records points and totals correctly', () async {
      final repo = InMemoryJuniorEnrichmentRepository();
      await repo.addPoint(
        studentId: 'std-01',
        studentName: 'Test Junior',
        category: 'Honesty',
        points: 10,
      );
      final all = await repo.fetchPoints();
      expect(all.any((p) => p.category == 'Honesty' && p.points == 10), isTrue);
    });
  });
}
