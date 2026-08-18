// The Annual Result module's three tabs, over the real providers: the yearly
// aggregate, the class summaries, and the students a report card can be drawn
// for. All three read the SAME year-filtered exam set, so a year with no exams
// is empty everywhere and a year with exams is empty nowhere.

import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/exams/presentation/pages/shared_exam_pages.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

void main() {
  useHiveTestBoxes();

  const seeded = (curriculum: CurriculumType.junior, academicYearId: 'ay-2026-27');
  const barren = (curriculum: CurriculumType.junior, academicYearId: 'ay-2024-25');

  late ProviderContainer container;
  setUp(() => container = ProviderContainer());
  tearDown(() => container.dispose());

  test('Annual Results aggregates every student who sat an exam that year',
      () async {
    final rows = await container.read(annualResultsForYearProvider(seeded).future);
    expect(rows, isNotEmpty);
    // Ranked best-first, and each average is a real percentage of real exams.
    expect(rows.first.averagePercent, greaterThanOrEqualTo(rows.last.averagePercent));
    for (final r in rows) {
      expect(r.examCount, greaterThan(0));
      expect(r.averagePercent, inInclusiveRange(0, 100));
      expect(r.studentName, isNotEmpty);
    }
  });

  test('Class Results summarise the same year, per class', () async {
    final classes = await container.read(classResultsForYearProvider(seeded).future);
    expect(classes, isNotEmpty);
    for (final c in classes) {
      expect(c.studentCount, greaterThan(0));
      expect(c.averagePercent, inInclusiveRange(0, 100));
    }
    // Every class summarised is one the year's exams were held for.
    final rows = await container.read(annualResultsForYearProvider(seeded).future);
    expect(
      classes.fold<int>(0, (n, c) => n + c.studentCount),
      lessThanOrEqualTo(rows.length),
    );
  });

  test('Student Report Card lists roster students and opens their own results',
      () async {
    final students = await container.read(reportCardStudentsProvider(seeded).future);
    expect(students, isNotEmpty);
    expect(students.map((s) => s.name).toList(), orderedEquals(
      [...students.map((s) => s.name)]..sort(),
    ));

    final detail = await container.read(
      examsForYearAndStudentProvider((
        curriculum: seeded.curriculum,
        academicYearId: seeded.academicYearId,
        studentId: students.first.id,
      )).future,
    );
    expect(detail, isNotEmpty);
    for (final d in detail) {
      expect(d.totalMaxMarks, greaterThan(0));
    }
  });

  test('a year with no exams is empty on all three tabs, not just one',
      () async {
    expect(await container.read(annualResultsForYearProvider(barren).future), isEmpty);
    expect(await container.read(classResultsForYearProvider(barren).future), isEmpty);
    expect(await container.read(reportCardStudentsProvider(barren).future), isEmpty);
  });
}
