// Renders every Finance screen at a phone width and at a desktop width and
// asserts nothing overflowed or threw.
//
// This is the project's standing way of verifying responsiveness (a
// phone-width render catches overflows a desktop render never shows), and it
// is what guards the module's layout-sensitive surfaces: the dashboard's
// collection card (a Column with a Spacer inside a fixed-height chart slot,
// plus a donut that only appears above a width threshold), the report
// picker's three long segment labels, and the amount/method field pair on the
// payment form.
//
// It asserts on rendering only, never on seeded content — the repositories are
// empty under test, so each page renders its empty/loading state, which is
// exactly the state a layout is most likely to get wrong.

import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/finance/presentation/pages/challan_page.dart';
import 'package:edumanage/features/finance/presentation/pages/class_fee_plan_page.dart';
import 'package:edumanage/features/finance/presentation/pages/complete_fee_reports_page.dart';
import 'package:edumanage/features/finance/presentation/pages/finance_dashboard_page.dart';
import 'package:edumanage/features/finance/presentation/pages/new_admission_page.dart';
import 'package:edumanage/features/finance/presentation/pages/new_classes_page.dart';
import 'package:edumanage/features/finance/presentation/pages/scholarship_page.dart';
import 'package:edumanage/features/finance/presentation/pages/scholarships_given_page.dart';
import 'package:edumanage/features/finance/presentation/pages/student_fee_plan_page.dart';
import 'package:edumanage/features/finance/presentation/pages/yearly_reports_page.dart';
import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/finance/domain/entities/fee_challan.dart';
import 'package:edumanage/features/finance/domain/entities/finance_summary.dart';
import 'package:edumanage/features/finance/presentation/controllers/challan_controller.dart';
import 'package:edumanage/features/finance/presentation/controllers/finance_dashboard_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/hive_test_env.dart';

/// Serves a fixed [FinanceSummary] so the dashboard's *data* layout is what
/// gets measured. Without this the page only ever renders its empty state
/// under test, and the KPI row, stacked bar and donut go unexercised.
class _StubFinanceDashboard extends FinanceDashboardController {
  _StubFinanceDashboard(this.summary);

  final FinanceSummary summary;

  @override
  Future<FinanceSummary> build() async => summary;
}

/// Two challans wide enough to exercise every column of the ledger — the
/// longest realistic student name, class, title and amount — so the width
/// guard below measures the table at its true size, not at the width of
/// whatever happens to be seeded.
class _StubChallans extends ChallanController {
  @override
  Future<List<FeeChallan>> build() async => [
    FeeChallan(
      id: 'c1',
      challanNo: 'CH-0005',
      schoolId: 's',
      studentId: 'std-1',
      studentName: 'Ibrahim Sheikh',
      className: 'Grade 8 - A',
      title: 'Transport Fee — July',
      amount: 10500,
      arrears: 2500,
      issueDate: DateTime(2026, 7, 1),
      dueDate: DateTime(2026, 7, 26),
      status: FeeStatus.pending,
      installmentNumber: 1,
    ),
    FeeChallan(
      id: 'c2',
      challanNo: 'CH-0008',
      schoolId: 's',
      studentId: 'std-2',
      studentName: 'Ayaan Khan',
      className: 'Grade 6 - A',
      title: 'Tuition Fee — July',
      amount: 2500,
      amountPaid: 2500,
      issueDate: DateTime(2026, 7, 1),
      dueDate: DateTime(2026, 8, 6),
      status: FeeStatus.paid,
      installmentNumber: 1,
    ),
  ];
}


void main() {
  // Repositories under these pages are Hive-backed; open the boxes.
  useHiveTestBoxesOnce();
  Future<void> pumpAt(
    WidgetTester tester,
    Widget page,
    Size size, {
    List<Override> overrides = const [],
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppThemes.themeFor(AppThemeId.cleanBlue),
          home: Scaffold(body: page),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  // Narrow enough to force every stacked/wrapping branch; wide enough to force
  // the side-by-side ones.
  const phone = Size(420, 900);
  const desktop = Size(1400, 1000);

  final pages = <String, Widget Function()>{
    'Finance dashboard': () => const FinanceDashboardPage(),
    'Challans': () => const ChallanPage(),
    'Class fee plans': () => const ClassFeePlanPage(),
    'Student fee plans': () => const StudentFeePlanPage(),
    'New admission': () => const NewAdmissionPage(),
    'New classes': () => const NewClassesPage(),
    'Scholarships': () => const ScholarshipPage(),
    'Scholarships given': () => const ScholarshipsGivenPage(),
    'Complete fee reports': () => const CompleteFeeReportsPage(),
    'Yearly reports': () => const YearlyReportsPage(),
  };

  for (final entry in pages.entries) {
    testWidgets('${entry.key} renders at phone width', (tester) async {
      await pumpAt(tester, entry.value(), phone);
    });

    testWidgets('${entry.key} renders at desktop width', (tester) async {
      await pumpAt(tester, entry.value(), desktop);
    });
  }

  // The dashboard's data layout is the module's most layout-sensitive surface:
  // a Column with a Spacer inside a fixed-height chart slot, a stacked bar,
  // and a donut that appears only above a width threshold. Each case is a
  // different branch through that card.
  final summaries = <String, FinanceSummary>{
    'a healthy term': const FinanceSummary(
      expected: 1250000,
      collected: 1060000,
      pending: 190000,
      defaulters: 3,
      overdue: 74000,
      arrears: 41000,
      partiallyPaid: 6,
    ),
    // Nothing billed yet — every band is zero and the rate divides by zero.
    'a term with nothing billed': const FinanceSummary(
      expected: 0,
      collected: 0,
      pending: 0,
      defaulters: 0,
    ),
    // Nothing collected — the bar is entirely overdue and the rate is 0%.
    'a term collecting nothing': const FinanceSummary(
      expected: 480000,
      collected: 0,
      pending: 480000,
      defaulters: 12,
      overdue: 480000,
      arrears: 480000,
    ),
  };

  for (final entry in summaries.entries) {
    for (final (label, size) in [('phone', phone), ('desktop', desktop)]) {
      testWidgets('Finance dashboard shows ${entry.key} at $label width', (
        tester,
      ) async {
        await pumpAt(
          tester,
          const FinanceDashboardPage(),
          size,
          overrides: [
            financeDashboardControllerProvider.overrideWith(
              () => _StubFinanceDashboard(entry.value),
            ),
          ],
        );
        expect(find.text('Collection Rate'), findsOneWidget);
      });
    }
  }

  // The challan ledger is the widest table in the app (eleven columns). It has
  // to fit the page on a desktop without sideways scrolling, and it is one
  // careless `columnSpacing` bump or verbose column heading away from not
  // fitting — so the budget is asserted rather than eyeballed.
  //
  // Measured against the *viewport* the table scrolls inside: AppDataTable
  // stretches the table to at least the viewport width, so a table that fits
  // reports exactly the viewport width and one that doesn't reports more.
  //
  // 1400 is the floor: below roughly a 1300px window the eleven columns
  // genuinely need more room than the page has, and scrolling is the honest
  // answer. Above it — including every window at or past the 1440 page cap —
  // the table must fit outright.
  for (final w in [1400.0, 1440.0, 1680.0]) {
    testWidgets('Challan ledger fits without sideways scroll at ${w}px', (
      tester,
    ) async {
      await pumpAt(
        tester,
        const ChallanPage(),
        Size(w, 1400),
        overrides: [challanControllerProvider.overrideWith(_StubChallans.new)],
      );

      final table = find.byType(DataTable);
      expect(table, findsOneWidget, reason: 'stubbed rows should render');
      final tableWidth = tester.renderObject<RenderBox>(table).size.width;
      final viewportWidth = tester
          .renderObject<RenderBox>(
            find
                .ancestor(
                  of: table,
                  matching: find.byType(SingleChildScrollView),
                )
                .first,
          )
          .size
          .width;

      expect(
        tableWidth,
        // Half a pixel of tolerance: stretching the table to fill the viewport
        // lands on 1438.0000000000002 rather than 1438.0, and no one has ever
        // scrolled a table sideways by two femtometres.
        lessThanOrEqualTo(viewportWidth + 0.5),
        reason:
            'Challan table needs ${tableWidth.toStringAsFixed(0)}px but only '
            'has ${viewportWidth.toStringAsFixed(0)}px at a ${w}px window, so '
            'it scrolls sideways. Reclaim width (column spacing, a shorter '
            'heading, tighter row actions) rather than dropping a column.',
      );
    });
  }

  testWidgets('Complete fee reports switches variants at phone width', (
    tester,
  ) async {
    // The three-way report picker is the widest control in the module; on a
    // phone it scrolls sideways rather than overflowing, and each variant has
    // to lay out in that width too.
    await pumpAt(tester, const CompleteFeeReportsPage(), phone);
    for (final label in ['Detailed Finance Report', 'Student Fee Plan']) {
      await tester.tap(find.text(label).last, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
