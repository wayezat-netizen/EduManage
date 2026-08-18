// The performance reports' arithmetic: the grade scale the tables and their
// legend share, the period that decides which exams and which days a report
// covers, and the averages the class table and a student's own sheet both read
// from.

import 'package:edumanage/features/exams/domain/entities/academic_calendar.dart';
import 'package:edumanage/features/exams/data/repositories/mock/mock_exam_data.dart';
import 'package:edumanage/features/exams/domain/entities/exam_result.dart';
import 'package:edumanage/features/exams/domain/entities/grade_scale.dart';
import 'package:edumanage/features/exams/domain/entities/report_period.dart';
import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/exams/presentation/controllers/class_performance_providers.dart';
import 'package:edumanage/features/exams/presentation/controllers/exam_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

final _term = Term(
  id: 't1',
  academicYearId: 'ay',
  name: 'First Term',
  startDate: DateTime(2026, 8),
  endDate: DateTime(2026, 12, 20),
);

const _subjects = [
  PerformanceSubject(subjectId: 's1', subjectName: 'English', maxMarks: 100),
  PerformanceSubject(subjectId: 's2', subjectName: 'Maths', maxMarks: 50),
  PerformanceSubject(subjectId: 's3', subjectName: 'Science', maxMarks: 100),
];

PerformanceRow _row(
  String id,
  Map<String, double> marks, {
  int absentPeriod = 0,
  int absentTerm = 0,
}) => PerformanceRow(
  studentId: id,
  studentName: 'Student $id',
  rollNo: id,
  marksBySubject: marks,
  absentDaysInPeriod: absentPeriod,
  absentDaysInTerm: absentTerm,
);

ClassPerformance _performance(List<PerformanceRow> rows) => ClassPerformance(
  className: 'Class 1',
  classTeacherName: 'Ali Raza',
  period: ReportPeriod.term(_term),
  subjects: _subjects,
  rows: rows,
  schoolDaysInPeriod: 19,
  schoolDaysInTerm: 64,
  scale: GradeScale.standard,
);

/// Weekdays between the term's start and today — the ceiling on how many days
/// the register could possibly have been taken.
int _weekdaysSoFar(ClassPerformance data) {
  final today = DateTime.now();
  var count = 0;
  for (
    var day = data.period.termStart;
    !day.isAfter(data.period.termEnd) && !day.isAfter(today);
    day = day.add(const Duration(days: 1))
  ) {
    if (day.weekday != DateTime.saturday && day.weekday != DateTime.sunday) {
      count++;
    }
  }
  return count;
}

void main() {
  useHiveTestBoxes();
  _subjectsByName();

  // Drives the real provider over the in-memory exam, mark and attendance
  // repositories — the part the pure-arithmetic tests above cannot reach is
  // the single day-by-day pass over the register.
  group('classPerformanceProvider', () {
    late ProviderContainer container;

    setUp(() => container = ProviderContainer());
    tearDown(() => container.dispose());

    Future<ClassPerformance> report({DateTime? month}) async {
      final terms = await container.read(termsProvider.future);
      return container.read(
        classPerformanceProvider((
          curriculumType: CurriculumType.junior,
          classId: 'g-class-1',
          termId: terms.first.id,
          month: month,
        )).future,
      );
    }

    test('counts school days from the register, once per day', () async {
      final data = await report();

      expect(data.schoolDaysInTerm, greaterThan(0));
      // A term report's own window IS the term, so the two tallies agree.
      expect(data.schoolDaysInPeriod, data.schoolDaysInTerm);
      // Weekends are never school days.
      expect(data.schoolDaysInTerm, lessThanOrEqualTo(_weekdaysSoFar(data)));
    });

    test('takes its roster — and roll numbers — from the register', () async {
      final data = await report();

      expect(data.rows, isNotEmpty);
      expect(data.rows.every((r) => r.rollNo.isNotEmpty), isTrue);
      expect(data.rows.every((r) => r.studentName.isNotEmpty), isTrue);
      // Names are listed alphabetically, as on the reference sheets.
      final names = data.rows.map((r) => r.studentName).toList();
      expect(names, orderedEquals([...names]..sort()));
    });

    test('nobody is absent more often than the class met', () async {
      final data = await report();

      for (final row in data.rows) {
        expect(row.absentDaysInTerm, lessThanOrEqualTo(data.schoolDaysInTerm));
        expect(
          row.absentDaysInPeriod,
          lessThanOrEqualTo(row.absentDaysInTerm),
        );
      }
    });

    test('a month with no exams still reports that month\'s attendance', () async {
      final terms = await container.read(termsProvider.future);
      final start = terms.first.startDate;
      final data = await report(month: DateTime(start.year, start.month));

      expect(data.period.isMonthly, isTrue);
      // No exam is dated into a seeded term, so there is nothing to grade —
      // but the register still has something to say.
      expect(data.rows, isNotEmpty);
      expect(data.schoolDaysInPeriod, lessThanOrEqualTo(data.schoolDaysInTerm));
      for (final row in data.rows) {
        expect(row.averageMark(data.subjects), 0);
      }
    });

    test('an unknown term is reported, not silently emptied', () async {
      expect(
        () => container.read(
          classPerformanceProvider((
            curriculumType: CurriculumType.junior,
            classId: 'g-class-1',
            termId: 'no-such-term',
            month: null,
          )).future,
        ),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('GradeScale', () {
    test('is the scale gradeFor applies', () {
      for (final pct in [0.0, 39.9, 40.0, 55.0, 65.0, 75.0, 85.0, 100.0]) {
        expect(GradeScale.standard.gradeFor(pct), gradeFor(pct));
      }
    });

    test('grades each band at its boundary', () {
      expect(GradeScale.standard.gradeFor(90), 'A+');
      expect(GradeScale.standard.gradeFor(89.9), 'A');
      expect(GradeScale.standard.gradeFor(40), 'D');
      expect(GradeScale.standard.gradeFor(39.9), 'R');
      expect(GradeScale.standard.gradeFor(0), 'R');
    });

    test('the legend describes the same bands, with no gaps', () {
      final legend = GradeScale.standard.legend;
      expect(legend.first.letter, 'A+');
      expect(legend.first.range, '90-100');
      expect(legend.last.letter, 'R');
      expect(legend.last.range, '0-39');
      expect(legend.length, GradeScale.standard.bands.length);
    });
  });

  group('ReportPeriod', () {
    test('a term report spans the whole term', () {
      final period = ReportPeriod.term(_term);
      expect(period.isMonthly, isFalse);
      expect(period.start, DateTime(2026, 8, 1));
      expect(period.end, DateTime(2026, 12, 20));
      expect(period.label, 'First Term');
    });

    test('a monthly report is that month, clipped to the term', () {
      final september = ReportPeriod.month(_term, DateTime(2026, 9, 14));
      expect(september.start, DateTime(2026, 9, 1));
      expect(september.end, DateTime(2026, 9, 30));
      expect(september.label, 'September');

      // December's month runs to the 31st, the term stops on the 20th.
      final december = ReportPeriod.month(_term, DateTime(2026, 12));
      expect(december.end, DateTime(2026, 12, 20));
    });

    test('the "of Term" window is the term on a monthly report too', () {
      final september = ReportPeriod.month(_term, DateTime(2026, 9));
      expect(september.termStart, DateTime(2026, 8, 1));
      expect(september.termEnd, DateTime(2026, 12, 20));
    });

    test('lists every month the term touches', () {
      expect(ReportPeriod.term(_term).monthsInTerm, [
        DateTime(2026, 8),
        DateTime(2026, 9),
        DateTime(2026, 10),
        DateTime(2026, 11),
        DateTime(2026, 12),
      ]);
    });
  });

  group('PerformanceRow', () {
    test('averages only the subjects that have a mark', () {
      final row = _row('1', {'s1': 80, 's2': 40});
      // Marks: (80 + 40) / 2. Science is not counted — it has no mark.
      expect(row.averageMark(_subjects), 60);
      // Percentages: 80% and 80% — the 50-mark paper is not halved.
      expect(row.averagePercent(_subjects), 80);
      expect(row.averageGrade(_subjects, GradeScale.standard), 'A');
    });

    test('a student with nothing entered averages zero, not a crash', () {
      final row = _row('2', const {});
      expect(row.averageMark(_subjects), 0);
      expect(row.averagePercent(_subjects), 0);
      expect(row.averageGrade(_subjects, GradeScale.standard), 'R');
      expect(row.markFor('s1'), isNull);
      expect(row.percentFor(_subjects.first), isNull);
    });

    test('a subject percentage is against that subject\'s own maximum', () {
      final row = _row('3', {'s2': 25});
      expect(row.percentFor(_subjects[1]), 50);
    });

    test('a subject grade comes from the shared scale, or is absent', () {
      final row = _row('4', {'s1': 92, 's2': 20});
      expect(row.gradeFor(_subjects[0], GradeScale.standard), 'A+');
      // 20 of 50 is 40% — a D, not an R, because the paper's own max counts.
      expect(row.gradeFor(_subjects[1], GradeScale.standard), 'D');
      // Nothing entered is blank, never a grade for zero.
      expect(row.gradeFor(_subjects[2], GradeScale.standard), isNull);
    });
  });

  group('ClassPerformance', () {
    test('the subject average covers only students who sat it', () {
      final data = _performance([
        _row('1', {'s1': 90}),
        _row('2', {'s1': 70}),
        _row('3', const {}),
      ]);
      expect(data.subjectAverage(_subjects[0]), 80);
      expect(data.subjectAveragePercent(_subjects[0]), 80);
    });

    test('a column nobody sat has no average rather than zero', () {
      final data = _performance([_row('1', {'s1': 90})]);
      expect(data.subjectAverage(_subjects[2]), isNull);
      expect(data.subjectAveragePercent(_subjects[2]), isNull);
    });

    test('an empty class reports no averages and finds no student', () {
      final data = _performance(const []);
      expect(data.subjectAverage(_subjects[0]), isNull);
      expect(data.rowFor('1'), isNull);
    });

    test('a student is found by id, and keeps both absence tallies', () {
      final data = _performance([
        _row('1', {'s1': 50}, absentPeriod: 2, absentTerm: 9),
      ]);
      final row = data.rowFor('1');
      expect(row, isNotNull);
      expect(row!.absentDaysInPeriod, 2);
      expect(row.absentDaysInTerm, 9);
    });
  });
}

/// The subject list a class sits, keyed by whatever names it. Against the
/// school database the exam calendar only has the section's NAME to go on —
/// its id is a uuid — so name keys have to resolve as well as seeded ids do.
void _subjectsByName() {
  group('seedSubjectsForClass', () {
    List<String> namesFor(String key) =>
        [for (final s in seedSubjectsForClass(key)) s.subjectName];

    test('reads the grade out of a seeded id or a live class name', () {
      expect(namesFor('g-class-10b'), namesFor('10-B'));
      expect(namesFor('g-class-6'), namesFor('Grade 6'));
      expect(namesFor('g-ece-1'), namesFor('ECE 1-A'));
      expect(namesFor('Grade 9'), contains('Physics'));
      expect(namesFor('12-A'), contains('P.S'));
    });

    test('a uuid gets the generic list, never a grade guessed from its hex', () {
      expect(
        namesFor('3f2b9c14-5d8e-4a71-9b02-7c6e5a1d4f88'),
        ['English', 'Math', 'Science'],
      );
    });
  });
}
