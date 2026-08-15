/// HBL-style three-copy fee voucher generation.
/// Each [FeeChallan] is one student's own voucher: Bank, Accounts and Student
/// copies are printed together on one landscape A4 sheet.
library;

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../core/config/school_identity.dart';
import '../../../../core/utils/money_format.dart';
import '../../students/domain/entities/student.dart';
import '../../students/presentation/controllers/student_providers.dart' as admin;
import '../domain/entities/fee_challan.dart';

final studentByIdProvider = FutureProvider.family<Student?, String>((ref, studentId) async {
  final list = await ref.watch(admin.studentsProvider.future);
  for (final student in list) {
    if (student.id == studentId) return student;
  }
  return null;
});

String particularsFor(FeeChallan c) {
  final parts = <String>[
    if (c.arrears > 0) 'Arrears brought forward: ${formatPkr(c.arrears)}',
    if (c.received > 0) 'Already received: ${formatPkr(c.received)}',
  ];
  return parts.join(' | ');
}

String _date(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}-${value.month.toString().padLeft(2, '0')}-${value.year}';

pw.TextStyle _text({double size = 7, bool bold = false, PdfColor? color}) => pw.TextStyle(
  fontSize: size,
  fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
  color: color,
);

pw.Widget _line(String label, String value) => pw.Padding(
  padding: const pw.EdgeInsets.only(bottom: 2),
  child: pw.Row(children: [
    pw.SizedBox(width: 48, child: pw.Text(label, style: _text(size: 6.5, bold: true))),
    pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.only(left: 3, bottom: 1),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey600, width: .35)),
        ),
        child: pw.Text(value, style: _text(size: 6.5)),
      ),
    ),
  ]),
);

pw.Widget _feeRow(String label, String amount, {bool total = false}) => pw.Container(
  decoration: const pw.BoxDecoration(
    border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey400, width: .3)),
  ),
  padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2.8),
  child: pw.Row(children: [
    pw.Expanded(child: pw.Text(label, style: _text(size: 6.7, bold: total))),
    pw.SizedBox(
      width: 58,
      child: pw.Text(amount, textAlign: pw.TextAlign.right, style: _text(size: 6.7, bold: total)),
    ),
  ]),
);

pw.Widget _voucher(
  FeeChallan c, {
  required String copyLabel,
  required pw.ImageProvider logo,
}) {
  final title = c.title.length > 36 ? '${c.title.substring(0, 33)}...' : c.title;
  final nextDue = c.installmentNumber == null
      ? '-'
      : 'Next installment: ${_date(DateTime(c.dueDate.year, c.dueDate.month + 1, c.dueDate.day))}';
  return pw.Container(
    padding: const pw.EdgeInsets.fromLTRB(5, 4, 5, 5),
    decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.black, width: .55)),
    child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.SizedBox(width: 48, height: 48, child: pw.Image(logo, fit: pw.BoxFit.contain)),
        pw.Expanded(
          child: pw.Column(children: [
            pw.Text(copyLabel, style: _text(size: 7, bold: true)),
            pw.SizedBox(height: 2),
            pw.Text(SchoolIdentity.name.toUpperCase(), textAlign: pw.TextAlign.center,
                style: _text(size: 8.5, bold: true, color: PdfColors.blue900)),
            pw.Text(SchoolIdentity.city, style: _text(size: 8, bold: true, color: PdfColors.blue900)),
            pw.Text(SchoolIdentity.founded, style: _text(size: 6.5)),
          ]),
        ),
        pw.Container(
          width: 48,
          height: 50,
          padding: const pw.EdgeInsets.only(left: 4),
          decoration: const pw.BoxDecoration(
            border: pw.Border(left: pw.BorderSide(color: PdfColors.grey600, width: .4)),
          ),
          child: pw.Column(children: [
            pw.Text(SchoolIdentity.bankLabel, style: _text(size: 18, bold: true, color: PdfColor.fromInt(0xff008c6a))),
            pw.SizedBox(height: 5),
            pw.Text('HABIB BANK\nLIMITED', textAlign: pw.TextAlign.center, style: _text(size: 6.4, bold: true)),
          ]),
        ),
      ]),
      pw.SizedBox(height: 2),
      pw.Text(SchoolIdentity.bankInstructions, textAlign: pw.TextAlign.center, style: _text(size: 6.3, bold: true)),
      pw.SizedBox(height: 3),
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: const pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: PdfColors.grey500, width: .4), bottom: pw.BorderSide(color: PdfColors.grey500, width: .4)),
        ),
        child: pw.Text('QuickPay ID: ${c.challanNo ?? c.id}', textAlign: pw.TextAlign.center, style: _text(size: 6.5, bold: true)),
      ),
      pw.SizedBox(height: 4),
      pw.Row(children: [
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          _line('Form No.', c.challanNo ?? c.id),
          _line('Program', c.className),
          _line('Semester', c.billingPeriod ?? 'Academic Session'),
        ])),
        pw.SizedBox(width: 8),
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          _line('Issue Date', _date(c.issueDate)),
          _line('Due Date', _date(c.dueDate)),
          _line('Expiry Date', _date(c.dueDate)),
        ])),
      ]),
      pw.SizedBox(height: 3),
      pw.Text('In the bank statement, Form No. of the student should be quoted against credit.',
          textAlign: pw.TextAlign.center, style: _text(size: 6.9, bold: true)),
      pw.SizedBox(height: 3),
      _line('Credit', SchoolIdentity.bankName),
      _line('Received from', c.studentName),
      _line('Class / Roll', c.className),
      pw.SizedBox(height: 2),
      pw.Container(
        decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey500, width: .4)),
        child: pw.Column(children: [
          _feeRow('Admission Fee', c.title.contains('Admission') ? formatPkr(c.amount) : '-'),
          _feeRow('Annual / Registration Fee', '-'),
          _feeRow('Tuition Fee', c.title.contains('Tuition') ? formatPkr(c.amount) : '-'),
          _feeRow('Security / Lab / Sports Fee', '-'),
          _feeRow('Exam / Miscellaneous Fee', '-'),
          _feeRow(title, (!c.title.contains('Admission') && !c.title.contains('Tuition')) ? formatPkr(c.amount) : '-'),
          _feeRow('Arrears', c.arrears > 0 ? formatPkr(c.arrears) : '-'),
          _feeRow('Discount / Scholarship', '-'),
          _feeRow('Late Fee Fine', '-'),
          _feeRow('Total Fee Payable', formatPkr(c.balance), total: true),
        ]),
      ),
      pw.SizedBox(height: 3),
      pw.Text(nextDue, style: _text(size: 6.3, bold: true)),
      pw.SizedBox(height: 2),
      pw.Text('Please do not accept this fee voucher after ${_date(c.dueDate)}.', style: _text(size: 6.3, bold: true)),
      pw.Spacer(),
      pw.Text(SchoolIdentity.onlinePaymentNote, textAlign: pw.TextAlign.center, style: _text(size: 5.8)),
    ]),
  );
}

Future<pw.ImageProvider> _loadLogo() async {
  final data = await rootBundle.load(SchoolIdentity.logoAsset);
  return pw.MemoryImage(data.buffer.asUint8List());
}

Future<Uint8List> buildChallanPdf({required FeeChallan challan, required Student? student}) async {
  final doc = pw.Document();
  final logo = await _loadLogo();
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4.landscape,
    margin: const pw.EdgeInsets.all(10),
    build: (_) => pw.Row(children: [
      pw.Expanded(child: _voucher(challan, copyLabel: "Bank's Copy", logo: logo)),
      pw.SizedBox(width: 7),
      pw.Expanded(child: _voucher(challan, copyLabel: "Account's Copy", logo: logo)),
      pw.SizedBox(width: 7),
      pw.Expanded(child: _voucher(challan, copyLabel: "Student's Copy", logo: logo)),
    ]),
  ));
  return doc.save();
}

Future<Uint8List> buildChallansPdf(List<FeeChallan> challans) async {
  final doc = pw.Document();
  final logo = await _loadLogo();
  for (final challan in challans) {
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(10),
      build: (_) => pw.Row(children: [
        pw.Expanded(child: _voucher(challan, copyLabel: "Bank's Copy", logo: logo)),
        pw.SizedBox(width: 7),
        pw.Expanded(child: _voucher(challan, copyLabel: "Account's Copy", logo: logo)),
        pw.SizedBox(width: 7),
        pw.Expanded(child: _voucher(challan, copyLabel: "Student's Copy", logo: logo)),
      ]),
    ));
  }
  return doc.save();
}

Future<void> downloadChallanPdf({required BuildContext context, required FeeChallan challan, required Student? student}) async {
  try {
    final bytes = await buildChallanPdf(challan: challan, student: student);
    await Printing.sharePdf(bytes: bytes, filename: 'challan_${challan.challanNo ?? challan.id}.pdf');
  } catch (e) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not generate PDF: $e')));
  }
}

Future<void> printChallans(List<FeeChallan> challans) async {
  if (challans.isEmpty) return;
  await Printing.layoutPdf(name: 'fee-challans', onLayout: (_) => buildChallansPdf(challans));
}
