// Regressions for four screens that were reported dead in the deployed app:
// the Exams & Assessments evaluation sheet, Attendance Reports, and the Mark
// Attendance class picker.
//
// Each case pins the behaviour that was missing, not the layout — the layout is
// already covered by `uncovered_pages_responsive_test.dart`.

import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/attendance/data/repositories/mock/mock_attendance_data.dart';
import 'package:edumanage/features/attendance/presentation/pages/attendance_admin_pages.dart';
import 'package:edumanage/features/attendance/presentation/pages/mark_attendance_page.dart';
import 'package:edumanage/features/exams/presentation/pages/exam_assessment_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

void main() {
  useHiveTestBoxesOnce();

  Future<void> pump(
    WidgetTester tester,
    Widget page, {
    Size size = const Size(1400, 2400),
  }) async {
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
    await tester.pumpAndSettle();
  }

  /// Opens a [DropdownButtonFormField] by its label. The decorator is what
  /// receives the tap, not the floating label inside it.
  Future<void> openDropdown(WidgetTester tester, String fieldLabel) async {
    await tester.tap(
      find
          .ancestor(
            of: find.text(fieldLabel).last,
            matching: find.byType(InputDecorator),
          )
          .last,
    );
    await tester.pumpAndSettle();
  }

  /// Opens a [DropdownButtonFormField] by its label and taps one of its items.
  Future<void> pickOption(
    WidgetTester tester,
    String fieldLabel,
    String option,
  ) async {
    await openDropdown(tester, fieldLabel);
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  group('Attendance Reports', () {
    testWidgets('Create Report is enabled for "All classes"', (tester) async {
      await pump(tester, const AttendanceReportsPage());

      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Create Report'),
      );
      expect(
        button.onPressed,
        isNotNull,
        reason: 'no class picked means every class, not no report',
      );
    });

    testWidgets('an all-classes report spans more than one class', (
      tester,
    ) async {
      await pump(tester, const AttendanceReportsPage());
      // Narrowed to one curriculum so the report stays a few hundred rows.
      await pickOption(tester, 'Class Type', 'Cambridge (O/A)');
      await tester.tap(find.widgetWithText(FilledButton, 'Create Report'));
      await tester.pumpAndSettle();

      // The tally band replaces the "no report yet" state...
      expect(find.text('No report yet'), findsNothing);
      expect(find.text('PRESENT'), findsOneWidget);
      // ...and the extra Class column only a multi-class report needs is there.
      expect(find.text('Class'), findsWidgets);
    });

    testWidgets('the Section filter offers only sections that exist', (
      tester,
    ) async {
      await pump(tester, const AttendanceReportsPage());
      // Board classes are the split ones ("Class 9 - A (Girls)"), so A and B
      // are real options for them.
      await pickOption(tester, 'Class Type', 'Board / SSC');
      await openDropdown(tester, 'Section');
      expect(find.text('Section A'), findsOneWidget);
      expect(find.text('Section B'), findsOneWidget);
      expect(find.text('Section C'), findsNothing);
      await tester.tap(find.text('Section A').last);
      await tester.pumpAndSettle();

      // Every class left in the picker carries that section.
      await openDropdown(tester, 'Class');
      expect(find.textContaining('- B ('), findsNothing);
    });
  });

  group('Mark Attendance', () {
    testWidgets('narrowing the group drops a class it no longer contains', (
      tester,
    ) async {
      await pump(tester, const MarkAttendancePage());
      final juniorClass = seedClasses
          .firstWhere((c) => c.curriculumType == 'junior')
          .name;

      await pickOption(tester, 'Class', juniorClass);
      expect(find.text('Pick a class to begin'), findsNothing);

      // Switching to a group the picked class is not in used to leave the
      // Dropdown holding a value absent from its items, which asserts.
      await pickOption(tester, 'Group', 'Cambridge');
      expect(tester.takeException(), isNull);
      expect(find.text(juniorClass), findsNothing);
    });

  });

  group('Exams & Assessments evaluation sheet', () {
    testWidgets('loads the real roster and keeps saved marks', (tester) async {
      await pump(tester, const ExamAssessmentPage());

      // The page opens on the first class; the sheet must show ITS students,
      // not the three hardcoded names it used to carry.
      final klass = seedClasses.first;
      final firstStudent = seedRosters()[klass.id]!.first;
      expect(find.text('Ali Khan'), findsNothing);

      await tester.tap(find.widgetWithText(FilledButton, 'Open').first);
      await tester.pumpAndSettle();
      expect(find.text('Class Performance evaluation'), findsOneWidget);
      // findsWidgets, not findsOneWidget: the generated roster draws from a
      // shorter name list than the class has students, so names repeat.
      expect(find.text(firstStudent.studentName), findsWidgets);

      await tester.enterText(find.byType(TextField).at(1), '17');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save Marks'));
      await tester.pumpAndSettle();
      expect(find.text('Class Performance evaluation'), findsNothing);

      // Reopening reads the sheet back rather than starting blank.
      await tester.tap(find.widgetWithText(FilledButton, 'Open').first);
      await tester.pumpAndSettle();
      expect(find.text('17'), findsOneWidget);
    });

    testWidgets('a mark column refuses more than the assessment maximum', (
      tester,
    ) async {
      await pump(tester, const ExamAssessmentPage());
      // Class Performance is out of 20.
      await tester.tap(find.widgetWithText(FilledButton, 'Open').first);
      await tester.pumpAndSettle();

      final firstMarkBox = find.byType(TextField).at(1);
      await tester.enterText(firstMarkBox, '20');
      await tester.pumpAndSettle();
      expect(find.text('20'), findsWidgets);

      await tester.enterText(firstMarkBox, '200');
      await tester.pumpAndSettle();
      expect(find.text('200'), findsNothing);
    });

    testWidgets('Term Remarks takes a written remark, not five scores', (
      tester,
    ) async {
      await pump(tester, const ExamAssessmentPage());
      await tester.tap(find.widgetWithText(FilledButton, 'Open').last);
      await tester.pumpAndSettle();

      expect(find.text('Term Remarks evaluation'), findsOneWidget);
      expect(find.text('Remark'), findsOneWidget);
      expect(find.text('Marks 1'), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Save Remarks'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Teacher remark').first,
        'Steady progress',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save Remarks'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Open').last);
      await tester.pumpAndSettle();
      expect(find.text('Steady progress'), findsOneWidget);
    });

    testWidgets('the sheet fits a phone without overflowing', (tester) async {
      await pump(
        tester,
        const ExamAssessmentPage(),
        size: const Size(420, 1400),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Open').first);
      await tester.pumpAndSettle();
      expect(find.text('Class Performance evaluation'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
