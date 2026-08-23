// Smoke test for the Finance module screens: pumps each page inside a themed
// ProviderScope (mock repositories are the default wiring) and confirms it
// builds past its loading state and renders real seeded content — catching
// runtime wiring errors that `flutter analyze` cannot (bad provider use,
// missing theme extension, null asserts, etc.).

import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/finance/data/repositories/mock/mock_finance_data.dart';
import 'package:edumanage/features/finance/presentation/pages/challan_page.dart';
import 'package:edumanage/features/finance/presentation/pages/challan_print_page.dart';
import 'package:edumanage/features/finance/presentation/pages/class_fee_plan_page.dart';
import 'package:edumanage/features/finance/presentation/pages/complete_fee_reports_page.dart';
import 'package:edumanage/features/finance/presentation/pages/new_admission_page.dart';
import 'package:edumanage/features/finance/presentation/pages/new_classes_page.dart';
import 'package:edumanage/features/finance/presentation/pages/scholarship_page.dart';
import 'package:edumanage/features/finance/presentation/pages/scholarships_given_page.dart';
import 'package:edumanage/features/finance/presentation/pages/student_fee_plan_page.dart';
import 'package:edumanage/features/finance/presentation/pages/yearly_reports_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

void main() {
  // Repositories under these pages are Hive-backed; open the boxes.
  useHiveTestBoxesOnce();
  Future<void> pumpPage(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1200, 2000);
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

  testWidgets(
    'Challan page renders seeded challans (post AppDataTable migration)',
    (tester) async {
      await pumpPage(tester, const ChallanPage());
      expect(find.text('Fee Challans'), findsOneWidget);
      expect(find.text(rosterStudentName('std-01', '')), findsWidgets);
      // 'Receive' is the primary action (renamed from 'Pay' in the fee-workflow pass).
      expect(find.text('Receive'), findsWidgets);
    },
  );

  testWidgets('Complete Fee Reports shows the 3 audit variants', (
    tester,
  ) async {
    await pumpPage(tester, const CompleteFeeReportsPage());
    // Complete Finance Report (default) shows the grand-total tiles.
    expect(find.text('Total Expected (Grand Total)'), findsOneWidget);
    expect(find.text('Installments (Total)'), findsOneWidget);
    // The three report segments are present.
    expect(find.text('Complete Finance Report'), findsWidgets);
    expect(find.text('Detailed Finance Report'), findsWidgets);
    expect(find.text('Student Fee Plan'), findsWidgets);

    // Switch to the Student Fee Plan variant → seeded student rows appear.
    await tester.tap(find.text('Student Fee Plan').last);
    await tester.pumpAndSettle();
    expect(find.text(rosterStudentName('std-01', '')), findsWidgets);
  });

  testWidgets('Class Fee Plan renders seeded plans', (tester) async {
    await pumpPage(tester, const ClassFeePlanPage());
    expect(find.text('Class Fee Plans'), findsOneWidget);
    // Class names come from the shared roster, so assert the roster's own
    // spelling rather than a hardcoded label.
    expect(find.text(rosterClassNameOf('std-01')), findsWidgets);
  });

  testWidgets('Student Fee Plan renders seeded plans', (tester) async {
    await pumpPage(tester, const StudentFeePlanPage());
    expect(find.text('Student Fee Plans'), findsOneWidget);
    expect(find.text(rosterStudentName('std-01', '')), findsWidgets);
  });

  testWidgets('New Classes lists the class without a plan', (tester) async {
    await pumpPage(tester, const NewClassesPage());
    expect(find.text('List of New Classes'), findsOneWidget);
    // Renders the queue with its per-row action. Which specific classes are in
    // the queue is a data rule, asserted in finance_data_consistency_test —
    // here the table is paginated, so a named class may sit on a later page.
    expect(find.text('Create Plan'), findsWidgets);
    expect(find.text('No fee plan configured'), findsWidgets);
  });

  testWidgets('New Admission lists students without a plan', (tester) async {
    await pumpPage(tester, const NewAdmissionPage());
    expect(find.text('New Admission'), findsOneWidget);
    // std-07 Hania Malik (from the shared roster) has no seeded student plan.
    expect(find.text('Hania Malik'), findsWidgets);
  });

  testWidgets('New Admission View opens a stable details page', (tester) async {
    await pumpPage(tester, const NewAdmissionPage());
    await tester.tap(find.text('View').first);
    await tester.pumpAndSettle();

    expect(find.text('Admission Details'), findsOneWidget);
    expect(find.text('Back to admissions'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Scholarship renders seeded awards', (tester) async {
    await pumpPage(tester, const ScholarshipPage());
    expect(find.text('Scholarships'), findsWidgets);
    expect(find.text('Need Based'), findsWidgets);
  });

  testWidgets('Scholarships Given shows the approval queue', (tester) async {
    await pumpPage(tester, const ScholarshipsGivenPage());
    expect(find.text('Scholarships Given'), findsOneWidget);
    expect(find.text('Approve'), findsWidgets);
  });

  testWidgets('Complete Fee Reports renders the breakdown', (tester) async {
    await pumpPage(tester, const CompleteFeeReportsPage());
    expect(find.text('Complete Fee Reports'), findsWidgets);
    // The By Class/By Student breakdown lives under the Detailed variant.
    await tester.tap(find.text('Detailed Finance Report').last);
    await tester.pumpAndSettle();
    expect(find.text('By Class'), findsWidgets);
  });

  testWidgets('Challan print preview renders', (tester) async {
    await pumpPage(tester, const ChallanPrintPage());
    // Renders its chrome and the print action; the slip is artwork with
    // positioned fields, and the three copies (Bank/OEC/Candidate) come from
    // the PDF template in challan_pdf.dart.
    expect(find.text('Print Challan'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Print'), findsWidgets);
  });

  testWidgets('Yearly Reports renders seeded years', (tester) async {
    await pumpPage(tester, const YearlyReportsPage());
    expect(find.text('Yearly Reports'), findsOneWidget);
    // The report groups live challans into academic sessions (July–June), so
    // the row shown is the current session — derived here the same way rather
    // than hardcoded, which would have re-broken every July.
    final now = DateTime.now();
    final startYear = now.month >= DateTime.july ? now.year : now.year - 1;
    expect(find.text('$startYear-${startYear + 1}'), findsOneWidget);
  });
}
