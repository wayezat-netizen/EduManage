/// Shared PDF-generation + student-lookup logic for fee challans.
library;

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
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

// Landscape template, THREE copies side by side: Bank | OEC | Candidate.
const double kChallanImgW = 1508;
const double kChallanImgH = 1043;
const double kChallanColumnWidth = kChallanImgW / 3;

class ChallanFieldSpec {
  const ChallanFieldSpec({
    required this.left,
    required this.top,
    required this.w,
    required this.h,
    required this.text,
    this.align = TextAlign.left,
    this.bold = false,
    this.fontScale = 1,
    this.maskBackground = false,
    this.maxLines = 1,
  });

  final double left, top, w, h;
  final String text;
  final TextAlign align;
  final bool bold;
  final double fontScale;
  final bool maskBackground;
  final int maxLines;
}

String _fmtDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.year}';

String _fmtAmount(num amount) {
  final whole = amount.round().toString();
  final buffer = StringBuffer();
  for (int i = 0; i < whole.length; i++) {
    if (i != 0 && (whole.length - i) % 3 == 0) buffer.write(',');
    buffer.write(whole[i]);
  }
  return 'Rs. ${buffer.toString()}';
}

List<ChallanFieldSpec> _fieldsForOneColumn({
  required FeeChallan challan,
  required Student? student,
}) {
  final applicantName = (student?.displayName.trim().isNotEmpty ?? false)
      ? student!.displayName
      : challan.studentName;

  final fatherName = student?.fatherName?.trim() ?? '';

  // Challan's own guardianCnic wins (per-challan override); fall back to
  // the student's b-form/CNIC on file.
  final cnic = (challan.guardianCnic?.trim().isNotEmpty ?? false)
      ? challan.guardianCnic!.trim()
      : (student?.bFormCnic?.trim() ?? '');

  // Same pattern for contact: challan.contactNo first, then guardianPhone,
  // then the address block's mobile as a last resort.
  final contact = (challan.contactNo?.trim().isNotEmpty ?? false)
      ? challan.contactNo!.trim()
      : (student?.guardianPhone?.trim().isNotEmpty ?? false)
          ? student!.guardianPhone!.trim()
          : (student?.address?.mobile?.trim() ?? '');

  final amount = _fmtAmount(challan.amount);
  final dated = _fmtDate(challan.issueDate);

  return [
    // "Name (Block Letters):"
    ChallanFieldSpec(
      left: 175,
      top: 338,
      w: 310,
      h: 30,
      text: applicantName,
      fontScale: 0.85,
    ),
    // "Dated" box — near the top, over the day/month boxes (year "2023"
    // is already pre-printed on the template so we only write day-month).
    ChallanFieldSpec(
      left: 108,
      top: 278,
      w: 205,
      h: 38,
      text: '${challan.issueDate.day.toString().padLeft(2, '0')}-'
          '${challan.issueDate.month.toString().padLeft(2, '0')}',
      fontScale: 0.8,
    ),
    // Father's Name — small line under the Name line.
    if (fatherName.isNotEmpty)
      ChallanFieldSpec(
        left: 235,
        top: 388,
        w: 255,
        h: 24,
        text: 'S/O $fatherName',
        fontScale: 0.6,
      ),

    // "Post Applied for:" — repurposed for Class / Section.
    ChallanFieldSpec(
      left: 185,
      top: 443,
      w: 305,
      h: 45,
      text: challan.title,
      fontScale: 0.85,
    ),

    // "Contact No."
    if (contact.isNotEmpty)
      ChallanFieldSpec(
        left: 100,
        top: 508,
        w: 385,
        h: 30,
        text: contact,
        fontScale: 0.85,
      ),

    // "CNIC No." boxes.
    if (cnic.isNotEmpty)
      ChallanFieldSpec(
        left: 100,
        top: 550,
        w: 385,
        h: 30,
        text: cnic,
        fontScale: 0.85,
      ),

    // "Dated" box — NOTE: coordinates below are an estimate, I haven't
    // seen this box's exact position on your template. Send a screenshot
    // if it lands on the wrong spot and I'll adjust left/top.
    ChallanFieldSpec(
      left: 300,
      top: 720,
      w: 90,
      h: 28,
      text: dated,
      fontScale: 0.75,
    ),

    // Amount cell — masks the pre-printed "1000", clipped to one line.
    ChallanFieldSpec(
      left: 402,
      top: 758,
      w: 93,
      h: 42,
      text: amount,
      align: TextAlign.center,
      bold: true,
      fontScale: 0.62,
      maskBackground: true,
    ),
  ];
}

List<ChallanFieldSpec> buildChallanFields({
  required FeeChallan challan,
  required Student? student,
}) {
  final oneColumn = _fieldsForOneColumn(challan: challan, student: student);
  final columnOffsets = [0.0, kChallanColumnWidth, kChallanColumnWidth * 2];

  return [
    for (final offset in columnOffsets)
      for (final f in oneColumn)
        ChallanFieldSpec(
          left: f.left + offset,
          top: f.top,
          w: f.w,
          h: f.h,
          text: f.text,
          align: f.align,
          bold: f.bold,
          fontScale: f.fontScale,
          maskBackground: f.maskBackground,
          maxLines: f.maxLines,
        ),
  ];
}

pw.MemoryImage? _cachedTemplateImage;

Future<pw.MemoryImage> _loadTemplateImage() async {
  final cached = _cachedTemplateImage;
  if (cached != null) return cached;
  final data = await rootBundle.load(
    'assets/images/future_foundation_challan.png',
  );
  final image = pw.MemoryImage(data.buffer.asUint8List());
  _cachedTemplateImage = image;
  return image;
}

Future<void> warmUpChallanTemplateCache() => _loadTemplateImage();

Future<Uint8List> buildChallanPdf({
  required FeeChallan challan,
  required Student? student,
}) async {
  final templateImage = await _loadTemplateImage();
  final fields = buildChallanFields(challan: challan, student: student);

  final doc = pw.Document();
  doc.addPage(
    pw.Page(
      pageFormat: const PdfPageFormat(kChallanImgW, kChallanImgH),
      margin: pw.EdgeInsets.zero,
      build: (context) {
        return pw.Stack(
          children: [
            pw.Positioned(
              left: 0,
              top: 0,
              child: pw.Image(
                templateImage,
                width: kChallanImgW,
                height: kChallanImgH,
                fit: pw.BoxFit.fill,
              ),
            ),
            for (final f in fields)
              pw.Positioned(
                left: f.left,
                top: f.top,
                child: pw.ClipRect(
                  child: pw.Container(
                    width: f.w,
                    height: f.h,
                    color: f.maskBackground ? PdfColors.white : null,
                    alignment: f.align == TextAlign.center
                        ? pw.Alignment.center
                        : pw.Alignment.centerLeft,
                    child: pw.Text(
                      f.text,
                      textAlign: f.align == TextAlign.center
                          ? pw.TextAlign.center
                          : pw.TextAlign.left,
                      maxLines: f.maxLines,
                      overflow: pw.TextOverflow.clip,
                      style: pw.TextStyle(
                        fontSize: 24 * f.fontScale,
                        fontWeight:
                            f.bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                        color: PdfColor.fromInt(0xFF1A1A1A),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );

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