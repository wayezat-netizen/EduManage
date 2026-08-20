import 'dart:io';

import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/finance/domain/entities/fee_challan.dart';
import 'package:edumanage/features/finance/domain/entities/fee_plan.dart';
import 'package:edumanage/features/finance/domain/entities/fee_voucher.dart';
import 'package:edumanage/features/finance/presentation/challan_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

FeeChallan _challan({int? installmentNumber = 1}) => FeeChallan(
  id: 'sample-001',
  schoolId: 'future-foundation-khp',
  studentId: 'student-001',
  studentName: 'Urooj Fatima',
  className: 'Class VI',
  title: 'Tuition Fee - August 2026',
  amount: 7500,
  issueDate: DateTime(2026, 8, 1),
  dueDate: DateTime(2026, 8, 10),
  status: FeeStatus.pending,
  challanNo: 'FFHSK-2026-0001',
  installmentNumber: installmentNumber,
  billingPeriod: '2026-08',
  feePlanId: 'plan-1',
);

const _plan = FeePlan(
  id: 'plan-1',
  schoolId: 'future-foundation-khp',
  scope: PlanScope.studentPlan,
  className: 'Class VI',
  studentId: 'student-001',
  studentName: 'Urooj Fatima',
  admission: 5000,
  annual: 5000,
  tuition: 30000,
  lateFee: 300,
  installments: 12,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the voucher bills the plan, not the challan title', () {
    final voucher = FeeVoucher.from(
      challan: _challan(),
      plan: _plan,
      grNo: 'GR-1201',
      fatherName: 'Shafqatullah Shaikh',
      sectionName: 'A',
      rollNo: '6-04',
    );

    final labels = voucher.lines.map((l) => l.label).toList();
    expect(labels, contains('Admission'));
    expect(labels, contains('Annual'));
    expect(labels, contains('Month Fee'));
    // A category the plan does not charge must not be printed at all.
    expect(labels, isNot(contains('Lab')));

    // The joining challan carries every one-time fee plus one month's tuition.
    expect(voucher.subTotal, closeTo(5000 + 5000 + 30000 / 12, 0.01));
    expect(voucher.lateFee, 300);
    expect(voucher.afterDueDate, closeTo(voucher.totalAmount + 300, 0.01));
    expect(voucher.grNo, 'GR-1201');
    expect(voucher.fatherName, 'Shafqatullah Shaikh');
  });

  test('a later installment bills the month fee alone', () {
    final voucher = FeeVoucher.from(
      challan: _challan(installmentNumber: 5),
      plan: _plan,
    );
    expect(voucher.lines.map((l) => l.label), ['Month Fee']);
    expect(voucher.subTotal, closeTo(30000 / 12, 0.01));
  });

  test('a scholarship discounts tuition only', () {
    final voucher = FeeVoucher.from(
      challan: _challan(),
      plan: _plan,
      tuitionDiscountPercent: 50,
    );
    final monthFee = voucher.lines
        .firstWhere((l) => l.label == 'Month Fee')
        .amount;
    expect(monthFee, closeTo(15000 / 12, 0.01));
    // The joining fees are untouched by a tuition scholarship.
    expect(
      voucher.lines.firstWhere((l) => l.label == 'Admission').amount,
      5000,
    );
  });

  test('with no plan on file the voucher shows the challan line only', () {
    final voucher = FeeVoucher.from(challan: _challan(), plan: null);
    expect(voucher.hasPlan, isFalse);
    expect(voucher.lines.single.label, 'Tuition Fee - August 2026');
    expect(voucher.lines.single.amount, 7500);
  });

  test('builds one three-copy voucher sheet', () async {
    final voucher = FeeVoucher.from(challan: _challan(), plan: _plan);
    final bytes = await buildChallanPdf(voucher: voucher);
    expect(bytes.length, greaterThan(1000));
    await Directory('output/pdf').create(recursive: true);
    await File(
      'output/pdf/future_foundation_sample_challan.pdf',
    ).writeAsBytes(bytes);
  });
}
