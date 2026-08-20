/// Printable performance reports — the class table (monthly or term) and one
/// student's own sheet.
///
/// Uses the same `pdf` + `printing` pair the fee challan already prints
/// through, so the app has one PDF toolchain rather than two.
library;

import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'controllers/class_performance_providers.dart';

/// Wide sheets are unreadable portrait once a class sits eight papers.
final _classPageFormat = PdfPageFormat.a4.landscape;

String _mark(double? value) => value == null ? '' : value.toStringAsFixed(0);

pw.Widget _head(String text, {double size = 7.5}) => pw.Padding(
  padding: const pw.EdgeInsets.symmetric(horizontal: 2, vertical: 3),
  child: pw.Text(
    text,
    textAlign: pw.TextAlign.center,
    style: pw.TextStyle(fontSize: size, fontWeight: pw.FontWeight.bold),
  ),
);

pw.Widget _cell(
  String text, {
  pw.TextAlign align = pw.TextAlign.center,
  bool bold = false,
}) => pw.Padding(
  padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 3),
  child: pw.Text(
    text,
    textAlign: align,
    // Long names wrap onto a second line instead of overflowing the cell.
    maxLines: 2,
    overflow: pw.TextOverflow.clip,
    style: pw.TextStyle(
      fontSize: 7.5,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    ),
  ),
);

pw.Widget _title(String text) => pw.Center(
  child: pw.Text(
    text,
    style: pw.TextStyle(
      fontSize: 15,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.red800,
    ),
  ),
);

pw.Widget _legend(ClassPerformance data, {required bool monthly}) {
  final bands = data.scale.legend
      .map((b) => '${b.letter} (${b.range})')
      .join(', ');
  final totals = [
    if (monthly)
      'Total Attendance Days of ${data.period.label}: ${data.schoolDaysInPeriod}',
    'Total Attendance Days of this term: ${data.schoolDaysInTerm}',
  ].join('     |     ');

  return pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.all(5),
    decoration: const pw.BoxDecoration(color: PdfColors.grey200),
    child: pw.Text(
      'Grades: $bands     |     $totals',
      style: const pw.TextStyle(fontSize: 7.5),
    ),
  );
}

/// The class table — one row per student, a Mark/Grade pair per subject.
Future<Uint8List> buildClassPerformancePdf(ClassPerformance data) async {
  final doc = pw.Document();
  final monthly = data.period.isMonthly;
  final subjects = data.subjects;

  // Header spans: every subject owns two columns, so the top row repeats the
  // subject name across both and the second row labels them.
  final topRow = <pw.Widget>[
    _head(''),
    _head(''),
    for (final s in subjects) ...[_head(s.subjectName), _head(s.subjectName)],
    _head('Student Average'),
    _head('Student Average'),
    _head('Attendance'),
    if (monthly) _head('Attendance'),
  ];
  final labelRow = <pw.Widget>[
    _head('Roll No'),
    _head('Student Name'),
    for (final _ in subjects) ...[_head('Mark'), _head('Grade')],
    _head('Average Mark'),
    _head('Average Grade'),
    if (monthly) _head('Absent Days of Month'),
    _head('Absent Days of Term'),
  ];

  final columnWidths = <int, pw.TableColumnWidth>{
    0: const pw.FixedColumnWidth(34),
    1: const pw.FixedColumnWidth(96),
  };

  doc.addPage(
    pw.MultiPage(
      pageFormat: _classPageFormat,
      margin: const pw.EdgeInsets.all(18),
      header: (context) => context.pageNumber == 1
          ? pw.SizedBox()
          : pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 6),
              child: pw.Text(
                '${data.className} — ${data.period.label} (continued)',
                style: const pw.TextStyle(fontSize: 8),
              ),
            ),
      build: (context) => [
        _title(
          monthly
              ? 'My Performance (Monthly Class Table) - ${data.period.label}'
              : 'Term Performance (Class Table)',
        ),
        pw.SizedBox(height: 4),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.end,
          children: [
            pw.Text(
              'Class: ${data.className}',
              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(width: 24),
            pw.Text(
              'Class Teacher: '
              '${data.classTeacherName.isEmpty ? "—" : data.classTeacherName}',
              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
        pw.SizedBox(height: 6),
        if (data.rows.isEmpty)
          pw.Text(
            'No students on the register for this class and period.',
            style: const pw.TextStyle(fontSize: 9),
          )
        else
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.5),
            columnWidths: columnWidths,
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.blue100),
                children: topRow,
              ),
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.blue100),
                children: labelRow,
              ),
              for (final row in data.rows)
                pw.TableRow(
                  children: [
                    _cell(row.rollNo),
                    _cell(row.studentName, align: pw.TextAlign.left),
                    for (final s in subjects) ...[
                      _cell(_mark(row.markFor(s.subjectId))),
                      _cell(row.gradeFor(s, data.scale) ?? ''),
                    ],
                    _cell(row.averageMark(subjects).toStringAsFixed(0)),
                    _cell(row.averageGrade(subjects, data.scale)),
                    if (monthly) _cell('${row.absentDaysInPeriod}'),
                    _cell('${row.absentDaysInTerm}'),
                  ],
                ),
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.blue100),
                children: [
                  _cell(''),
                  _cell('Average of Subject', bold: true),
                  for (final s in subjects) ...[
                    _cell(_mark(data.subjectAverage(s)), bold: true),
                    _cell(''),
                  ],
                  _cell(''),
                  _cell(''),
                  if (monthly) _cell(''),
                  _cell(''),
                ],
              ),
            ],
          ),
        pw.SizedBox(height: 8),
        _legend(data, monthly: monthly),
      ],
    ),
  );
  return doc.save();
}

/// One student's sheet: the subjects they sat, their mark and grade against
/// the class average, and the attendance behind it.
Future<Uint8List> buildStudentPerformancePdf({
  required ClassPerformance data,
  required PerformanceRow row,
}) async {
  final doc = pw.Document();
  final subjects = data.subjects;
  final monthly = data.period.isMonthly;

  pw.Widget kv(String k, String v) => pw.Row(
    children: [
      pw.Container(
        width: 90,
        padding: const pw.EdgeInsets.all(4),
        color: PdfColors.blue100,
        child: pw.Text(
          k,
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
      ),
      pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(4),
          child: pw.Text(v, style: const pw.TextStyle(fontSize: 9)),
        ),
      ),
    ],
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(24),
      build: (context) => [
        _title('My Performance - ${data.period.label}'),
        pw.SizedBox(height: 8),
        pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey600, width: 0.5),
          ),
          child: pw.Column(
            children: [
              kv('Roll No', row.rollNo.isEmpty ? '—' : row.rollNo),
              kv('Name', row.studentName),
              kv('Class', data.className),
              kv(
                'Class Teacher',
                data.classTeacherName.isEmpty ? '—' : data.classTeacherName,
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          'RESULT',
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        if (subjects.isEmpty)
          pw.Text(
            'No subjects were examined in this period.',
            style: const pw.TextStyle(fontSize: 9),
          )
        else
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.5),
            columnWidths: const {0: pw.FlexColumnWidth()},
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.blue100),
                children: [
                  _head('Subjects', size: 9),
                  _head('Mark', size: 9),
                  _head('Grade', size: 9),
                  _head('Class Average', size: 9),
                ],
              ),
              for (final s in subjects)
                pw.TableRow(
                  children: [
                    _cell(s.subjectName, align: pw.TextAlign.left),
                    _cell(_mark(row.markFor(s.subjectId))),
                    _cell(row.gradeFor(s, data.scale) ?? ''),
                    _cell(_mark(data.subjectAverage(s))),
                  ],
                ),
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.blue100),
                children: [
                  _cell('Average', bold: true),
                  _cell(row.averageMark(subjects).toStringAsFixed(0), bold: true),
                  _cell(row.averageGrade(subjects, data.scale), bold: true),
                  _cell(''),
                ],
              ),
            ],
          ),
        pw.SizedBox(height: 12),
        pw.Text(
          'ATTENDANCE',
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.5),
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.blue100),
              children: [
                _head(monthly ? data.period.label : 'Period', size: 9),
                _head('Term', size: 9),
              ],
            ),
            pw.TableRow(
              children: [
                _cell(
                  'Total Days: ${data.schoolDaysInPeriod}   '
                  'Absent Days: ${row.absentDaysInPeriod}',
                ),
                _cell(
                  'Total Days: ${data.schoolDaysInTerm}   '
                  'Absent Days: ${row.absentDaysInTerm}',
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 12),
        _legend(data, monthly: monthly),
      ],
    ),
  );
  return doc.save();
}

/// Sends the class table to the platform print dialog.
Future<void> printClassPerformance(ClassPerformance data) => Printing.layoutPdf(
  name: 'performance-${data.className}-${data.period.label}',
  format: _classPageFormat,
  onLayout: (_) => buildClassPerformancePdf(data),
);

/// Creates the same verified class sheet as printing, then hands it to the
/// platform's save/share UI as a PDF.
Future<void> downloadClassPerformance(ClassPerformance data) async {
  final safeClass = data.className.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_');
  final safePeriod = data.period.label.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_');
  await Printing.sharePdf(
    bytes: await buildClassPerformancePdf(data),
    filename: 'performance_${safeClass}_$safePeriod.pdf',
  );
}

/// Sends one student's sheet to the platform print dialog.
Future<void> printStudentPerformance({
  required ClassPerformance data,
  required PerformanceRow row,
}) => Printing.layoutPdf(
  name: 'performance-${row.studentName}-${data.period.label}',
  onLayout: (_) => buildStudentPerformancePdf(data: data, row: row),
);
