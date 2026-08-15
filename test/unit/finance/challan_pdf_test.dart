import 'dart:io';

import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/finance/domain/entities/fee_challan.dart';
import 'package:edumanage/features/finance/presentation/challan_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('builds one three-copy HBL voucher for its own student', () async {
    final challan = FeeChallan(
      id: 'sample-001',
      schoolId: 'future-foundation-khp',
      studentId: 'student-001',
      studentName: 'Ayesha Khan',
      className: 'Grade 6 - A',
      title: 'Tuition Fee - August 2026',
      amount: 8500,
      issueDate: DateTime(2026, 8, 14),
      dueDate: DateTime(2026, 8, 25),
      status: FeeStatus.pending,
      challanNo: 'FFHSK-2026-0001',
      installmentNumber: 1,
      billingPeriod: 'August 2026',
    );

    final bytes = await buildChallanPdf(challan: challan, student: null);
    expect(bytes.length, greaterThan(1000));
    await Directory('output/pdf').create(recursive: true);
    await File('output/pdf/future_foundation_sample_challan.pdf').writeAsBytes(bytes);
  });
}
