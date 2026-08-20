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
import 'package:edumanage/features/dashboard/presentation/widgets/performance_quick_card.dart';
import 'package:edumanage/features/exams/presentation/controllers/class_performance_providers.dart';
import 'package:edumanage/features/students/presentation/controllers/student_providers.dart'
    as students;
import 'package:edumanage/features/exams/presentation/controllers/exam_providers.dart';
import 'package:edumanage/features/exams/presentation/pages/class_performance_page.dart';
import 'package:edumanage/features/exams/presentation/pages/student_performance_page.dart';
import 'package:edumanage/features/exams/presentation/performance_pdf.dart';
import 'package:edumanage/features/exams/presentation/widgets/grade_legend.dart';
import 'package:edumanage/features/exams/presentation/widgets/performance_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:edumanage/core/error/failure.dart';
import 'package:edumanage/features/attendance/domain/entities/class_info.dart';
import 'package:edumanage/features/attendance/domain/entities/student_attendance.dart';
import 'package:edumanage/features/attendance/domain/repositories/attendance_repository.dart';
import 'package:edumanage/features/attendance/presentation/controllers/attendance_providers.dart';
import 'package:fpdart/fpdart.dart';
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

  // The report reads the register ONCE for the whole term. It used to walk the
  // term a day at a time — two remote queries per school day, ~220 round trips
  // for a five-month term, which hung the app against the live database when
  // "Get Result" was pressed.
  test('the aggregation reads the register once, not once per school day',
      () async {
    final register = _CountingAttendance();
    final container = ProviderContainer(
      overrides: [
        attendanceRepositoryProvider.overrideWithValue(register),
        termsProvider.overrideWith((ref) async => [_term]),
      ],
    );
    addTearDown(container.dispose);

    await container.read(
      classPerformanceProvider((
        curriculumType: CurriculumType.junior,
        classId: 'g-ece-1',
        termId: _term.id,
        month: null,
      )).future,
    );

    expect(register.rangeCalls, 1);
    expect(register.dayCalls, 0, reason: 'the day-by-day walk is back');
  });

  // The dashboard's Easy My Performance card is a shortcut into the real
  // report, not a place that renders one: the pickers come off the live class
  // list, and Get Result routes to the class table with that selection, so the
  // result is never left hidden below the fixed-height card.
  testWidgets('Easy My Performance routes to the class report', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(
            body: SizedBox(width: 340, child: PerformanceQuickCard()),
          ),
        ),
        GoRoute(
          path: '/admin/junior-performance-report',
          builder: (_, _) =>
              const Scaffold(body: Text('junior report opened')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          termsProvider.overrideWith((ref) async => [_term]),
          students.populatedClassesListProvider.overrideWith(
            (ref) async => [
              {'id': 'c1', 'name': 'Class 3B', 'studentCount': 3},
            ],
          ),
          classPerformanceProvider.overrideWith((ref, args) => _performance()),
        ],
        child: MaterialApp.router(
          theme: AppThemes.themeFor(AppThemeId.cleanBlue),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Idle: the pickers off the live roster, nothing computed in the card.
    expect(find.text('Class 3B'), findsOneWidget);
    expect(find.text('Get Result'), findsOneWidget);
    expect(find.text('Top of class'), findsNothing);

    await tester.tap(find.text('Get Result'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);

    // The selection is carried into the route the class table reads.
    expect(find.text('junior report opened'), findsOneWidget);
    final location = router.routerDelegate.currentConfiguration.uri;
    expect(location.path, '/admin/junior-performance-report');
    expect(location.queryParameters['class'], 'c1');
    expect(location.queryParameters['term'], 't1');
    expect(location.queryParameters['month'], 'term');
  });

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

/// Counts what the aggregation asks the register for.
class _CountingAttendance implements AttendanceRepository {
  int dayCalls = 0;
  int rangeCalls = 0;

  @override
  Future<Either<Failure, List<ClassInfo>>> teacherClasses() async =>
      const Right(<ClassInfo>[]);

  @override
  Future<Either<Failure, List<StudentAttendance>>> rosterForClass({
    required String classId,
    required DateTime date,
  }) async {
    dayCalls++;
    return const Right(<StudentAttendance>[]);
  }

  @override
  Future<Either<Failure, Map<DateTime, List<StudentAttendance>>>>
  rosterForRange({
    required String classId,
    required DateTime from,
    required DateTime to,
  }) async {
    rangeCalls++;
    return const Right(<DateTime, List<StudentAttendance>>{});
  }

  @override
  Future<Either<Failure, Unit>> saveAttendance({
    required String classId,
    required DateTime date,
    required List<StudentAttendance> entries,
  }) async => const Right(unit);
}
