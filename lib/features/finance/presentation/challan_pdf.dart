/// Shared PDF-generation + student-lookup logic for fee challans.
///
/// Both `challan_view_page.dart` (in-app preview) and
/// `student_fee_status_page.dart` (list-row quick download) use these same
/// functions, so:
///   1. There's only ONE [studentByIdProvider] definition (no duplicate
///      provider conflicts across files).
///   2. The template image is decoded ONCE and cached — every subsequent
///      download reuses the decoded [pw.MemoryImage] instead of re-reading
///      and re-decoding the PNG from assets, which is the main thing that
///      was making downloads feel slow.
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
import 'finance_format.dart';

/// Looks up a specific student by id from the shared admin roster — used
/// because a challan already carries its own [FeeChallan.studentId], so
/// callers don't need to go through the logged-in-user → student mapping;
/// they just need the *owner* of this particular challan.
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

// Native size of assets/images/future_foundation_challan.png (measured).
// Shared by the on-screen overlay AND the PDF export so both stay in sync.
const double kChallanImgW = 1024;
const double kChallanImgH = 1535;

/// One text field placed over the template, in template-pixel coordinates.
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
  });

  final double left, top, w, h;
  final String text;
  final TextAlign align;
  final bool bold;
  final double fontScale;
}

String _two(int n) => n.toString().padLeft(2, '0');

/// Single source of truth for every overlaid field — used to draw both the
/// on-screen preview and the exported PDF.
List<ChallanFieldSpec> buildChallanFields({
  required FeeChallan challan,
  required Student? student,
}) {
  final applicantName = (student?.displayName.trim().isNotEmpty ?? false)
      ? student!.displayName
      : challan.studentName;
  final fatherName = student?.fatherName?.trim();
  final dob = student?.dateOfBirth;
  final transactionRef = challan.challanNo ?? challan.id;
  final amount = formatPkr(challan.amount);

  return [
    // Post Name / Purpose  (row y 521–584)
    ChallanFieldSpec(left: 300, top: 521, w: 680, h: 63, text: challan.title),

    // Applicant's Name  (row y 584–646)
    ChallanFieldSpec(left: 300, top: 584, w: 680, h: 62, text: applicantName),

    // Father's / Guardian's Name  (row y 646–708)
    ChallanFieldSpec(
      left: 330,
      top: 646,
      w: 650,
      h: 62,
      text: fatherName?.isNotEmpty == true ? fatherName! : '',
    ),

    // Date of Birth  (row y 708–775)
    if (dob != null)
      ChallanFieldSpec(
        left: 340,
        top: 708,
        w: 420,
        h: 67,
        text: '${_two(dob.day)}/${_two(dob.month)}/${dob.year}',
        fontScale: 0.9,
      ),

    // Application Fee cell  (tall row y 1048–1197, col x 279–535)
    ChallanFieldSpec(
      left: 279,
      top: 1048,
      w: 256,
      h: 149,
      text: amount,
      align: TextAlign.center,
    ),

    // Total Amount cell  (tall row y 1048–1197, col x 763–1000)
    ChallanFieldSpec(
      left: 763,
      top: 1048,
      w: 237,
      h: 149,
      text: amount,
      align: TextAlign.center,
    ),

    // TOTAL row — Total Amount column  (y 1197–1236, x 763–1000)
    ChallanFieldSpec(
      left: 763,
      top: 1197,
      w: 237,
      h: 39,
      text: amount,
      align: TextAlign.center,
      bold: true,
    ),

    // Transaction ID  (row y 1274–1313)
    ChallanFieldSpec(
      left: 190,
      top: 1274,
      w: 500,
      h: 39,
      text: transactionRef,
      fontScale: 0.9,
    ),
  ];
}

// ---------------------------------------------------------------------------
// Cached template image — decoded once, reused for every PDF after that.
// This is the main speed fix: previously every download re-read the PNG
// from assets AND re-decoded it into a pw.MemoryImage from scratch.
// ---------------------------------------------------------------------------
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

/// Call this once (e.g. in main() or when the fee status page first loads)
/// to pre-warm the cache so the FIRST download is fast too, not just
/// subsequent ones.
Future<void> warmUpChallanTemplateCache() => _loadTemplateImage();

/// Builds the downloadable PDF — same template image, same field
/// coordinates as the on-screen preview, so what you see is what prints.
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
                child: pw.Container(
                  width: f.w,
                  height: f.h,
                  alignment: f.align == TextAlign.center
                      ? pw.Alignment.center
                      : pw.Alignment.centerLeft,
                  child: pw.Text(
                    f.text,
                    textAlign: f.align == TextAlign.center
                        ? pw.TextAlign.center
                        : pw.TextAlign.left,
                    maxLines: 2,
                    style: pw.TextStyle(
                      fontSize: 24 * f.fontScale,
                      fontWeight:
                          f.bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                      color: PdfColor.fromInt(0xFF1A1A1A),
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

/// Shared download action — call this from anywhere (list row, view page)
/// to trigger the actual save/share. Kept in one place so both entry points
/// behave identically.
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