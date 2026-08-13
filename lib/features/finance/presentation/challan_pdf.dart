/// Shared PDF-generation + student-lookup logic for fee challans.
///
/// Fully code-drawn — no background artwork/image. Mirrors the look of
/// admission_challan.dart so every challan the school produces (admission
/// and recurring fee) shares one visual language.
library;

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../core/utils/money_format.dart';
import '../../students/domain/entities/student.dart';
import '../../students/presentation/controllers/student_providers.dart' as admin;
import '../domain/entities/fee_challan.dart';

final studentByIdProvider = FutureProvider.family<Student?, String>((
  ref,
  studentId,
) async {
  final list = await ref.watch(admin.studentsProvider.future);
  try {
    return list.firstWhere((s) => s.id == studentId);
  } catch (_) {
    return null;
  }
});

const _schoolName = 'Future Foundation School';

/// Breakdown line under the fee table: how the printed total was reached.
/// Silent when there is nothing extra to explain.
String particularsFor(FeeChallan c) {
  final parts = <String>[
    if (c.arrears > 0) 'Arrears brought forward: ${formatPkr(c.arrears)}',
    if (c.received > 0) 'Already received: ${formatPkr(c.received)}',
  ];
  return parts.join('   •   ');
}

pw.Widget _infoRow(String k, String v) => pw.Padding(
  padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
  child: pw.Row(
    children: [
      pw.SizedBox(
        width: 110,
        child: pw.Text(
          k,
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
      ),
      pw.Expanded(
        child: pw.Text(
          v,
          style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
        ),
      ),
    ],
  ),
);

pw.Widget _cell(
  String text, {
  bool bold = false,
  PdfColor? color,
  pw.TextAlign align = pw.TextAlign.left,
}) => pw.Padding(
  padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
  child: pw.Text(
    text,
    textAlign: align,
    style: pw.TextStyle(
      fontSize: 9.5,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      color: color,
    ),
  ),
);

/// Builds one A4 challan page — student copy on top, accounts-office copy
/// (a compact duplicate) below, so the parent tears off a receipt.
Future<Uint8List> buildChallanPdf({
  required FeeChallan challan,
  required Student? student,
}) async {
  final doc = pw.Document();
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (context) => pw.Column(
        children: [
          _challanSlip(challan, copyLabel: 'Bank / Accounts Copy'),
          pw.SizedBox(height: 14),
          pw.Container(height: 1, color: PdfColors.grey400),
          pw.SizedBox(height: 14),
          _challanSlip(challan, copyLabel: 'Student / Guardian Copy'),
        ],
      ),
    ),
  );
  return doc.save();
}

pw.Widget _challanSlip(FeeChallan c, {required String copyLabel}) {
  final particulars = particularsFor(c);
  return pw.Container(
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
                    'Challan #: ${c.challanNo ?? c.id.substring(0, 8)}',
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
Future<Uint8List> buildChallansPdf(List<FeeChallan> challans) async {
  final doc = pw.Document();
  for (final c in challans) {
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => pw.Column(
          children: [
            _challanSlip(c, copyLabel: 'Bank / Accounts Copy'),
            pw.SizedBox(height: 14),
            pw.Container(height: 1, color: PdfColors.grey400),
            pw.SizedBox(height: 14),
            _challanSlip(c, copyLabel: 'Student / Guardian Copy'),
          ],
        ),
      ),
    );
  }
  return doc.save();
}

Future<void> downloadChallanPdf({
  required BuildContext context,
  required FeeChallan challan,
  required Student? student,
}) async {
  try {
    final bytes = await buildChallanPdf(challan: challan, student: student);
    final fileName = 'challan_${challan.challanNo ?? challan.id}.pdf';
    await Printing.sharePdf(bytes: bytes, filename: fileName);
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not generate PDF: $e')),
      );
    }
  }
}

/// Sends one or many challans straight to the platform print dialog.
Future<void> printChallans(List<FeeChallan> challans) async {
  if (challans.isEmpty) return;
  await Printing.layoutPdf(
    name: 'fee-challans',
    onLayout: (_) => buildChallansPdf(challans),
  );
}