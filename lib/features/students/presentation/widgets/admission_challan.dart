/// Admission fee challan — a professional, printable payment slip shown as
/// Step 1 of the guided Admission flow. Renders both an on-screen card (themed
/// via [AppTokens]) and a matching PDF for Print / Download (via the `printing`
/// package, which works on web + native).
library;

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../finance/presentation/finance_format.dart';

/// One line on the challan's fee breakdown.
typedef ChallanLine = ({String label, double amount});

/// All data a challan needs. Pure value object so it can drive both the widget
/// and the PDF.
class AdmissionChallanData {
  const AdmissionChallanData({
    required this.schoolName,
    required this.title,
    required this.issueDate,
    required this.dueDate,
    required this.billingMonth,
    required this.studentName,
    required this.rollNumber,
    required this.registrationNumber,
    required this.campus,
    required this.className,
    required this.description,
    required this.lines,
    this.lateFeePerDay = 50,
    this.challanNo,
  });

  final String schoolName;
  final String title;
  final DateTime issueDate;
  final DateTime dueDate;
  final String billingMonth;
  final String studentName;
  final String rollNumber;
  final String registrationNumber;
  final String campus;
  final String className;
  final String description;
  final List<ChallanLine> lines;
  final double lateFeePerDay;
  final String? challanNo;

  double get total => lines.fold(0, (s, l) => s + l.amount);

  /// Amount payable after the due date (adds a flat one-week late surcharge).
  double get afterDueTotal => total + lateFeePerDay * 7;
}

/// Print the challan via the platform print dialog.
Future<void> printChallan(AdmissionChallanData data) =>
    Printing.layoutPdf(onLayout: (format) async => _buildPdf(data, format));

/// Share / download the challan as a PDF file.
Future<void> downloadChallan(AdmissionChallanData data) async {
  final bytes = await _buildPdf(data, PdfPageFormat.a4);
  await Printing.sharePdf(
    bytes: bytes,
    filename: 'challan_${data.registrationNumber}.pdf',
  );
}

Future<Uint8List> _buildPdf(
  AdmissionChallanData d,
  PdfPageFormat format,
) async {
  final doc = pw.Document();
  pw.Widget infoRow(String k, String v) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
    child: pw.Row(
      children: [
        pw.SizedBox(
          width: 120,
          child: pw.Text(k, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        ),
        pw.Expanded(
          child: pw.Text(
            v,
            style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
          ),
        ),
      ],
    ),
  );

  doc.addPage(
    pw.Page(
      pageFormat: format,
      build: (context) => pw.Padding(
        padding: const pw.EdgeInsets.all(24),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Header
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 8),
              decoration: const pw.BoxDecoration(
                border: pw.Border(bottom: pw.BorderSide(width: 2, color: PdfColors.blue900)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        d.schoolName,
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.blue900,
                        ),
                      ),
                      pw.Text(d.title, style: const pw.TextStyle(fontSize: 11)),
                    ],
                  ),
                  pw.Text(
                    'Challan #: ${d.challanNo ?? d.registrationNumber}',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 12),
            // Info grid
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      infoRow('Student Name', d.studentName),
                      infoRow('Registration #', d.registrationNumber),
                      infoRow('Roll Number', d.rollNumber),
                      infoRow('Class', d.className),
                    ],
                  ),
                ),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      infoRow('Campus', d.campus),
                      infoRow('Billing Month', d.billingMonth),
                      infoRow('Issue Date', formatDate(d.issueDate)),
                      infoRow('Due Date', formatDate(d.dueDate)),
                    ],
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 8),
            infoRow('Description', d.description),
            pw.SizedBox(height: 12),
            // Fee breakdown table
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400),
              columnWidths: const {
                0: pw.FlexColumnWidth(3),
                1: pw.FlexColumnWidth(1),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.blue900),
                  children: [
                    _cell('Fee Description', bold: true, color: PdfColors.white),
                    _cell('Amount', bold: true, color: PdfColors.white, align: pw.TextAlign.right),
                  ],
                ),
                for (final l in d.lines)
                  pw.TableRow(
                    children: [
                      _cell(l.label),
                      _cell(formatPkr(l.amount), align: pw.TextAlign.right),
                    ],
                  ),
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _cell('Total Amount', bold: true),
                    _cell(formatPkr(d.total), bold: true, align: pw.TextAlign.right),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Text(
              'Payment Instructions',
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Bullet(
              text: 'Pay ${formatPkr(d.total)} on or before ${formatDate(d.dueDate)}.',
              style: const pw.TextStyle(fontSize: 9),
            ),
            pw.Bullet(
              text: 'After the due date, pay ${formatPkr(d.afterDueTotal)} '
                  '(includes a late surcharge of ${formatPkr(d.lateFeePerDay)} per day, capped for the first week).',
              style: const pw.TextStyle(fontSize: 9),
            ),
            pw.Bullet(
              text: 'A late fee of ${formatPkr(d.lateFeePerDay)} per day applies until the challan is cleared.',
              style: const pw.TextStyle(fontSize: 9),
            ),
            pw.SizedBox(height: 12),
            pw.Text(
              'Terms & Conditions',
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Fees once paid are non-refundable. This challan is valid only for the billing '
              'month stated above. Please retain the paid copy for your records. Admission is '
              'confirmed only after the challan is cleared and verified by the accounts office.',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
            ),
            pw.Spacer(),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Student / Guardian Copy', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
                pw.Text('Accounts Office Signature: ____________', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return doc.save();
}

pw.Widget _cell(
  String text, {
  bool bold = false,
  PdfColor? color,
  pw.TextAlign align = pw.TextAlign.left,
}) => pw.Padding(
  padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
  child: pw.Text(
    text,
    textAlign: align,
    style: pw.TextStyle(
      fontSize: 9,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      color: color,
    ),
  ),
);

/// On-screen challan card. Mirrors the PDF layout so what the user sees matches
/// what prints.
class AdmissionChallanCard extends StatelessWidget {
  const AdmissionChallanCard({
    super.key,
    required this.data,
    this.compact = false,
  });

  final AdmissionChallanData data;

  /// On-screen preview mode: drops the Payment Instructions and Terms blocks,
  /// which run to ~240px and are boilerplate the reader can't act on here. The
  /// printed and PDF copies build their own layout and still carry both, so
  /// nothing is lost from the slip the guardian actually receives.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    Widget kv(String k, String v) => Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 0 : 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(k, style: TextStyle(fontSize: 12, color: t.gray)),
          ),
          Expanded(
            child: Text(
              v,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    return Container(
      constraints: const BoxConstraints(maxWidth: 640),
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.border),
        borderRadius: BorderRadius.circular(t.radius),
        boxShadow: t.shadow,
      ),
      padding: EdgeInsets.all(compact ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: t.navy, width: 2)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data.schoolName,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: t.navy,
                        ),
                      ),
                      Text(data.title, style: TextStyle(color: t.text)),
                    ],
                  ),
                ),
                Text(
                  'Challan #\n${data.challanNo ?? data.registrationNumber}',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 11, color: t.gray),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            runSpacing: 4,
            children: [
              SizedBox(
                width: 280,
                child: Column(
                  children: [
                    kv('Student Name', data.studentName),
                    kv('Registration #', data.registrationNumber),
                    kv('Roll Number', data.rollNumber),
                    kv('Class', data.className),
                  ],
                ),
              ),
              SizedBox(
                width: 280,
                child: Column(
                  children: [
                    kv('Campus', data.campus),
                    kv('Billing Month', data.billingMonth),
                    kv('Issue Date', formatDate(data.issueDate)),
                    kv('Due Date', formatDate(data.dueDate)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          kv('Description', data.description),
          const SizedBox(height: 16),
          // Fee breakdown
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: t.border),
              borderRadius: BorderRadius.circular(t.radiusSm),
            ),
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: t.navy,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(t.radiusSm),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: const Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Fee Description',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        'Amount',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                for (final l in data.lines)
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: compact ? 4 : 8,
                    ),
                    child: Row(
                      children: [
                        Expanded(child: Text(l.label)),
                        Text(formatPkr(l.amount)),
                      ],
                    ),
                  ),
                Container(
                  decoration: BoxDecoration(
                    color: t.bg2,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(t.radiusSm),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Total Amount',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      Text(
                        formatPkr(data.total),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (compact)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Due ${formatDate(data.dueDate)} · '
                '${formatPkr(data.afterDueTotal)} after the due date. Full '
                'instructions and terms are on the printed challan.',
                style: TextStyle(fontSize: 11.5, color: t.gray),
              ),
            )
          else ...[
            const SizedBox(height: 16),
            _InstructionBlock(
              title: 'Payment Instructions',
              icon: Icons.info_outline_rounded,
              color: t.royal,
              lines: [
                'Pay ${formatPkr(data.total)} on or before ${formatDate(data.dueDate)}.',
                'After due date: ${formatPkr(data.afterDueTotal)} (late surcharge applies).',
                'Late fee of ${formatPkr(data.lateFeePerDay)} per day until cleared.',
              ],
            ),
            const SizedBox(height: 12),
            _InstructionBlock(
              title: 'Terms & Conditions',
              icon: Icons.gavel_rounded,
              color: t.gray,
              lines: const [
                'Fees once paid are non-refundable.',
                'Valid only for the billing month stated above.',
                'Admission is confirmed only after the challan is cleared.',
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _InstructionBlock extends StatelessWidget {
  const _InstructionBlock({
    required this.title,
    required this.icon,
    required this.color,
    required this.lines,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(fontWeight: FontWeight.w700, color: t.text),
            ),
          ],
        ),
        const SizedBox(height: 4),
        for (final l in lines)
          Padding(
            padding: const EdgeInsets.only(left: 22, top: 2),
            child: Text('•  $l', style: TextStyle(fontSize: 12, color: t.gray)),
          ),
      ],
    );
  }
}
