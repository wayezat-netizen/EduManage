/// HBL-style three-copy fee voucher generation.
/// Each [FeeChallan] is one student's own voucher: Bank, Accounts and Student
/// copies are printed together on one landscape A4 sheet.
library;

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
  Student? student,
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
            pw.SizedBox(height: 2),
            pw.Text(SchoolIdentity.name.toUpperCase(), textAlign: pw.TextAlign.center,
                style: _text(size: 8.5, bold: true, color: PdfColors.blue900)),
            pw.Text('HIGHER SECONDARY SCHOOL', style: _text(size: 7.2, bold: true, color: PdfColors.blue900)),
            pw.Text('Fee Challan — $copyLabel', style: _text(size: 6.6, bold: true)),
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
          _line('Student Name', c.studentName),
          _line('Class', c.className),
          _line('Status', c.settlementStatus.toUpperCase()),
        ])),
        pw.SizedBox(width: 8),
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          _line('Issue Date', _date(c.issueDate)),
          _line('Due Date', _date(c.dueDate)),
          _line('Expiry Date', _date(c.dueDate)),
        ])),
      ]),
      pw.SizedBox(height: 3),
      pw.Container(
        decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey500, width: .4)),
        child: pw.Column(children: [
          pw.Container(
            color: PdfColors.grey200,
            padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: pw.Row(children: [
              pw.Expanded(child: pw.Text('Particulars', style: _text(size: 6.7, bold: true))),
              pw.SizedBox(width: 58, child: pw.Text('Amount', textAlign: pw.TextAlign.right, style: _text(size: 6.7, bold: true))),
            ]),
          ),
          _feeRow(title, formatPkr(c.amount)),
          if (c.arrears > 0) _feeRow('Arrears brought forward', formatPkr(c.arrears)),
          if (c.received > 0) _feeRow('Already received', '- ${formatPkr(c.received)}'),
          _feeRow('Total Payable', formatPkr(c.balance), total: true),
        ]),
      ),
      pw.SizedBox(height: 3),
      pw.Text('Payment Instructions', style: _text(size: 6.7, bold: true)),
      pw.Text('• Pay ${formatPkr(c.balance)} on or before ${_date(c.dueDate)}.  • Fees once paid are non-refundable.', style: _text(size: 5.8)),
      pw.SizedBox(height: 3),
      _line('Form No.', c.challanNo ?? c.id),
      _line('Program', c.className),
      _line('Semester', c.billingPeriod ?? 'Academic Session'),
      _line('Roll No.', student?.rollNumber ?? '—'),
      pw.SizedBox(height: 2),
      pw.Text('In the bank statement, Form No. of the student should be quoted against credit.',
          textAlign: pw.TextAlign.center, style: _text(size: 6.1, bold: true)),
      _line('Credit', c.schoolAccountNo ?? SchoolIdentity.bankName),
      _line('Received from', c.studentName),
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
      pw.Text(nextDue, style: _text(size: 6.1, bold: true)),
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
      pw.Expanded(child: _voucher(challan, copyLabel: "Bank's Copy", logo: logo, student: student)),
      pw.SizedBox(width: 7),
      pw.Expanded(child: _voucher(challan, copyLabel: "Account's Copy", logo: logo, student: student)),
      pw.SizedBox(width: 7),
      pw.Expanded(child: _voucher(challan, copyLabel: "Student's Copy", logo: logo, student: student)),
    ]),
  ));
  return doc.save();
}

/*
pw.Widget _challanSlip(FeeChallan c, {required String copyLabel}) {
    padding: const pw.EdgeInsets.all(18),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: PdfColors.grey400),
      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Header
        pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(width: 2, color: PdfColors.blue900),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    _schoolName,
                    style: pw.TextStyle(
                      fontSize: 17,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue900,
                    ),
                  ),
                  pw.Text(
                    'Fee Challan — ${c.title}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Challan #: ${c.shortRef}',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                  pw.Text(
                    copyLabel,
                    style: pw.TextStyle(
                      fontSize: 8,
                      color: PdfColors.grey600,
                      fontStyle: pw.FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 10),

        // Info grid
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _infoRow('Student Name', c.studentName),
                  _infoRow('Class', c.className),
                  if (c.installmentNumber != null)
                    _infoRow('Installment', '#${c.installmentNumber}'),
                ],
              ),
            ),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _infoRow('Issue Date', c.issueDateFormatted),
                  _infoRow(
                    'Due Date',
                    '${c.dueDate.day.toString().padLeft(2, '0')}-'
                        '${c.dueDate.month.toString().padLeft(2, '0')}-'
                        '${c.dueDate.year}',
                  ),
                  _infoRow('Status', c.settlementStatus.toUpperCase()),
                ],
              ),
            ),
          ],
        ),
        if (c.contactNo?.trim().isNotEmpty ?? false)
          _infoRow('Contact No.', c.contactNo!.trim()),
        if (c.guardianCnic?.trim().isNotEmpty ?? false)
          _infoRow('Guardian CNIC', c.guardianCnic!.trim()),
        if (c.schoolAccountNo?.trim().isNotEmpty ?? false)
          _infoRow('Bank Account', c.schoolAccountNo!.trim()),

        pw.SizedBox(height: 10),

        // Fee table
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey400),
          columnWidths: const {0: pw.FlexColumnWidth(3), 1: pw.FlexColumnWidth(1)},
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.blue900),
              children: [
                _cell('Particulars', bold: true, color: PdfColors.white),
                _cell('Amount', bold: true, color: PdfColors.white, align: pw.TextAlign.right),
              ],
            ),
            pw.TableRow(
              children: [
                _cell(c.title),
                _cell(formatPkr(c.amount), align: pw.TextAlign.right),
              ],
            ),
            if (c.arrears > 0)
              pw.TableRow(
                children: [
                  _cell('Arrears brought forward'),
                  _cell(formatPkr(c.arrears), align: pw.TextAlign.right),
                ],
              ),
            if (c.received > 0)
              pw.TableRow(
                children: [
                  _cell('Received'),
                  _cell('- ${formatPkr(c.received)}', align: pw.TextAlign.right),
                ],
              ),
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey200),
              children: [
                _cell('Balance Payable', bold: true),
                _cell(formatPkr(c.balance), bold: true, align: pw.TextAlign.right),
              ],
            ),
          ],
        ),
        if (particulars.isNotEmpty) ...[
          pw.SizedBox(height: 4),
          pw.Text(
            particulars,
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ],

        pw.SizedBox(height: 10),
        pw.Bullet(
          text: 'Pay ${formatPkr(c.balance)} on or before '
              '${c.dueDate.day.toString().padLeft(2, '0')}-'
              '${c.dueDate.month.toString().padLeft(2, '0')}-'
              '${c.dueDate.year}.',
          style: const pw.TextStyle(fontSize: 8.5),
        ),
        pw.Bullet(
          text: 'Fees once paid are non-refundable. Please retain this '
              'copy for your records.',
          style: const pw.TextStyle(fontSize: 8.5),
        ),
        if (c.footerNote?.trim().isNotEmpty ?? false)
          pw.Bullet(
            text: c.footerNote!.trim(),
            style: const pw.TextStyle(fontSize: 8.5),
          ),

        pw.SizedBox(height: 10),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              copyLabel,
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
            ),
            pw.Text(
              'Accounts Office Signature: ____________',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Builds one PDF document containing every challan in [challans] — used for
/// "Print Challan For Class" bulk printing. Each challan gets its own page.
}
*/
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
