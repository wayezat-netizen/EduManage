// The Fee Voucher workflow, end to end through the real widgets:
// a challan + the student's fee plan → the voucher screen shows the school's
// actual fee breakdown (not the challan title), the identity fields the printed
// voucher carries, and Print / Download actions that are wired up.

import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/finance/domain/entities/fee_challan.dart';
import 'package:edumanage/features/finance/domain/entities/fee_plan.dart';
import 'package:edumanage/features/finance/domain/entities/fee_voucher.dart';
import 'package:edumanage/features/finance/presentation/controllers/challan_controller.dart';
import 'package:edumanage/features/finance/presentation/controllers/fee_voucher_providers.dart';
import 'package:edumanage/features/finance/presentation/pages/challan_print_page.dart';
import 'package:edumanage/features/finance/presentation/pages/challan_view_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

final _challan = FeeChallan(
  id: 'ch-1',
  schoolId: 's1',
  studentId: 'stu-1',
  studentName: 'Urooj Fatima',
  className: 'Class VI',
  title: 'Tuition Fee - August 2026',
  amount: 7500,
  issueDate: DateTime(2026, 8, 1),
  dueDate: DateTime(2026, 8, 10),
  status: FeeStatus.pending,
  challanNo: 'FFHSK-2026-0001',
  installmentNumber: 1,
  billingPeriod: '2026-08',
  feePlanId: 'plan-1',
);

const _plan = FeePlan(
  id: 'plan-1',
  schoolId: 's1',
  scope: PlanScope.studentPlan,
  className: 'Class VI',
  studentId: 'stu-1',
  studentName: 'Urooj Fatima',
  admission: 5000,
  annual: 5000,
  tuition: 30000,
  lateFee: 300,
  installments: 12,
);

final _voucher = FeeVoucher.from(
  challan: _challan,
  plan: _plan,
  grNo: 'GR-1201',
  fatherName: 'Shafqatullah Shaikh',
  sectionName: 'A',
  rollNo: '6-04',
);

class _StubChallans extends ChallanController {
  @override
  Future<List<FeeChallan>> build() async => [_challan];
}

Future<void> _pump(WidgetTester tester, Widget page, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        challanControllerProvider.overrideWith(_StubChallans.new),
        // The voucher is resolved from the roster + fee plans in the real app;
        // pinning it here keeps this test about how the voucher is *rendered*.
        feeVoucherProvider(_challan).overrideWith((ref) async => _voucher),
      ],
      child: MaterialApp(
        theme: AppThemes.themeFor(
          AppThemeId.cleanBlue,
        ).copyWith(splashFactory: NoSplash.splashFactory),
        home: Scaffold(body: page),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  useHiveTestBoxesOnce();

  testWidgets('the voucher prints the fee plan, not the challan title', (
    tester,
  ) async {
    await _pump(
      tester,
      ChallanCard(voucher: _voucher),
      const Size(900, 1600),
    );

    // Real categories from the plan.
    expect(find.text('Admission'), findsOneWidget);
    expect(find.text('Annual'), findsOneWidget);
    expect(find.text('Month Fee'), findsOneWidget);
    expect(find.text('Sub Total'), findsOneWidget);
    expect(find.text('Total Amount'), findsOneWidget);
    // A category the plan does not charge is absent — never a placeholder row.
    expect(find.text('Lab'), findsNothing);
    expect(find.text('Security / Lab / Sports Fee'), findsNothing);

    // Identity fields the printed voucher carries.
    expect(find.text('GR #'), findsOneWidget);
    expect(find.text('GR-1201'), findsOneWidget);
    expect(find.text("Father's Name"), findsOneWidget);
    expect(find.text('Shafqatullah Shaikh'), findsOneWidget);
    expect(find.text('Section'), findsOneWidget);
    expect(find.text('Fee Month'), findsWidgets);

    // The late fee the plan charges drives the after-due-date figure.
    expect(find.textContaining('After Due Date'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the voucher screen offers Print and Download', (tester) async {
    await _pump(
      tester,
      const ChallanPrintPage(challanId: 'ch-1'),
      const Size(1400, 1600),
    );

    expect(find.widgetWithText(FilledButton, 'Print'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Download'), findsOneWidget);
    expect(find.textContaining('Urooj Fatima'), findsWidgets);
    // The preview underneath is the same card the PDF mirrors.
    expect(find.byType(ChallanCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an unknown challan id shows a not-found state, not a crash', (
    tester,
  ) async {
    await _pump(
      tester,
      const ChallanPrintPage(challanId: 'does-not-exist'),
      const Size(1200, 900),
    );
    expect(find.text('Challan not found'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the voucher lays out on a phone without throwing', (
    tester,
  ) async {
    await _pump(tester, ChallanCard(voucher: _voucher), const Size(420, 2200));
    expect(tester.takeException(), isNull);
  });
}
