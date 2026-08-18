// The three performance reports: the class table (monthly and term), a
// student's own sheet, and the PDFs all three print.
//
// Rendered at a phone width and a desktop width — the class grid scrolls
// sideways inside its own box, so neither may overflow the page. Same recipe
// as `management_responsive_test.dart`.

import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/exams/domain/entities/academic_calendar.dart';
import 'package:edumanage/features/exams/domain/entities/grade_scale.dart';
import 'package:edumanage/features/exams/domain/entities/report_period.dart';
import 'package:edumanage/features/exams/presentation/controllers/class_performance_providers.dart';
import 'package:edumanage/features/exams/presentation/pages/class_performance_page.dart';
import 'package:edumanage/features/exams/presentation/pages/student_performance_page.dart';
import 'package:edumanage/features/exams/presentation/performance_pdf.dart';
import 'package:edumanage/features/exams/presentation/widgets/grade_legend.dart';
import 'package:edumanage/features/exams/presentation/widgets/performance_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

final _term = Term(
  id: 't1',
  academicYearId: 'ay',
  name: 'First Term',
  startDate: DateTime(2026, 8),
  endDate: DateTime(2026, 12, 20),
);

const _subjects = [
  PerformanceSubject(subjectId: 's1', subjectName: 'ACCOUNTING', maxMarks: 100),
  PerformanceSubject(
    subjectId: 's2',
    subjectName: 'BUSINESS STUDIES',
    maxMarks: 100,
  ),
  PerformanceSubject(subjectId: 's3', subjectName: 'MATHEMATICS', maxMarks: 50),
];

PerformanceRow _row(
  String id,
  String name,
  Map<String, double> marks, {
  int absentPeriod = 0,
  int absentTerm = 0,
}) => PerformanceRow(
  studentId: id,
  studentName: name,
  rollNo: id,
  marksBySubject: marks,
  absentDaysInPeriod: absentPeriod,
  absentDaysInTerm: absentTerm,
);

ClassPerformance _performance({
  bool monthly = true,
  List<PerformanceRow>? rows,
  List<PerformanceSubject> subjects = _subjects,
  String className = 'O Level 3B',
  String teacher = 'ALI RAZA',
}) => ClassPerformance(
  className: className,
  classTeacherName: teacher,
  period: monthly
      ? ReportPeriod.month(_term, DateTime(2026, 9))
      : ReportPeriod.term(_term),
  subjects: subjects,
  rows:
      rows ??
      [
        _row('2562', 'ABDUL RAUF', {'s1': 88, 's2': 61}, absentPeriod: 2, absentTerm: 2),
        // Nothing entered — the blank row the reference sheets are full of.
        _row('3147', 'ABDUL SAMAD', const {}),
        _row(
          '715',
          'SYED MUHAMMAD KOMAIL KIRMANI OF THE VERY LONG NAME',
          {'s3': 25},
          absentTerm: 4,
        ),
      ],
  schoolDaysInPeriod: 19,
  schoolDaysInTerm: 64,
  scale: GradeScale.standard,
);

void main() {
  useHiveTestBoxesOnce();

  Future<void> pumpAt(WidgetTester tester, Widget page, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppThemes.themeFor(AppThemeId.cleanBlue),
          home: Scaffold(body: page),
        ),
      ),
    );
    // Bounded pumps, not pumpAndSettle: these pages sit in a loading state
    // while the Hive-backed repositories resolve, and an overflow throws
    // during layout anyway.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  }

  const phone = Size(420, 900);
  const desktop = Size(1400, 1000);

  for (final size in [phone, desktop]) {
    testWidgets('Performance Report page renders at $size', (tester) async {
      await pumpAt(
        tester,
        const ClassPerformancePage(curriculumType: CurriculumType.cambridge),
        size,
      );
    });

    testWidgets('Student portal My Performance renders at $size', (
      tester,
    ) async {
      await pumpAt(tester, const StudentOwnPerformancePage(), size);
    });

    testWidgets('the monthly class grid renders at $size', (tester) async {
      await pumpAt(tester, PerformanceGrid(data: _performance()), size);
      expect(find.text('ABDUL RAUF'), findsOneWidget);
      expect(find.text('Absent Days of Month'), findsOneWidget);
      expect(find.text('Average of Subject'), findsOneWidget);
    });

    testWidgets('the term class grid drops the month column at $size', (
      tester,
    ) async {
      await pumpAt(
        tester,
        PerformanceGrid(data: _performance(monthly: false)),
        size,
      );
      expect(find.text('Absent Days of Month'), findsNothing);
      expect(find.text('Absent Days of Term'), findsOneWidget);
    });

    testWidgets('a student sheet renders at $size', (tester) async {
      final data = _performance();
      await pumpAt(
        tester,
        StudentPerformanceView(data: data, row: data.rows.first),
        size,
      );
      expect(find.text('RESULT'), findsOneWidget);
      expect(find.text('ATTENDANCE'), findsOneWidget);
    });

    testWidgets('a class with no students renders its empty state at $size', (
      tester,
    ) async {
      await pumpAt(
        tester,
        PerformanceGrid(data: _performance(rows: const [])),
        size,
      );
    });

    testWidgets('a student sheet with no subjects renders at $size', (
      tester,
    ) async {
      final data = _performance(
        subjects: const [],
        rows: [_row('1', 'NO PAPERS', const {})],
      );
      await pumpAt(
        tester,
        StudentPerformanceView(data: data, row: data.rows.first),
        size,
      );
      expect(find.text('No subjects examined'), findsOneWidget);
    });
  }

  testWidgets('the legend prints the same bands the tables grade with', (
    tester,
  ) async {
    await pumpAt(
      tester,
      const GradeLegend(trailing: ['Total Attendance Days of this term: 64']),
      const Size(1400, 400),
    );
    expect(find.textContaining('A+ (90-100)'), findsOneWidget);
    expect(
      find.text('Total Attendance Days of this term: 64'),
      findsOneWidget,
    );
  });

  group('PDF generation', () {
    test('builds the monthly class table', () async {
      final bytes = await buildClassPerformancePdf(_performance());
      expect(bytes.lengthInBytes, greaterThan(0));
    });

    test('builds the term class table', () async {
      final bytes = await buildClassPerformancePdf(
        _performance(monthly: false),
      );
      expect(bytes.lengthInBytes, greaterThan(0));
    });

    test('builds a class table with no students', () async {
      final bytes = await buildClassPerformancePdf(
        _performance(rows: const []),
      );
      expect(bytes.lengthInBytes, greaterThan(0));
    });

    test('builds a class table with no subjects and no teacher', () async {
      final bytes = await buildClassPerformancePdf(
        _performance(subjects: const [], teacher: ''),
      );
      expect(bytes.lengthInBytes, greaterThan(0));
    });

    test('builds a class table wide enough to need a second page', () async {
      final subjects = [
        for (var i = 0; i < 10; i++)
          PerformanceSubject(
            subjectId: 's$i',
            subjectName: 'SUBJECT NUMBER $i',
            maxMarks: 100,
          ),
      ];
      final rows = [
        for (var i = 0; i < 60; i++)
          _row('$i', 'STUDENT NUMBER $i WITH A VERY LONG NAME INDEED', {
            's0': 55,
          }),
      ];
      final bytes = await buildClassPerformancePdf(
        _performance(subjects: subjects, rows: rows),
      );
      expect(bytes.lengthInBytes, greaterThan(0));
    });

    test('builds a student sheet, marks or no marks', () async {
      final data = _performance();
      for (final row in data.rows) {
        final bytes = await buildStudentPerformancePdf(data: data, row: row);
        expect(bytes.lengthInBytes, greaterThan(0));
      }
    });

    test('builds a student sheet for a period with no subjects', () async {
      final data = _performance(
        subjects: const [],
        rows: [_row('1', 'NO PAPERS', const {})],
      );
      final bytes = await buildStudentPerformancePdf(
        data: data,
        row: data.rows.first,
      );
      expect(bytes.lengthInBytes, greaterThan(0));
    });
  });
}
