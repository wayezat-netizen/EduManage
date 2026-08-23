import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../cmr/presentation/controllers/cmr_providers.dart'
    show cmrClassRosterProvider;
import '../../../attendance/domain/entities/student_attendance.dart';

class CsvAttendanceRow {
  final int lineNumber;
  final String rollNo;
  final String studentName;
  final String dateStr;
  final String status;
  final String term;
  final bool isValid;
  final String? errorMessage;

  CsvAttendanceRow({
    required this.lineNumber,
    required this.rollNo,
    required this.studentName,
    required this.dateStr,
    required this.status,
    required this.term,
    required this.isValid,
    this.errorMessage,
  });
}

class CsvAttendanceImportDialog extends ConsumerStatefulWidget {
  const CsvAttendanceImportDialog({
    super.key,
    required this.classId,
    required this.className,
    required this.onImportConfirmed,
    this.defaultTerm = 'Term 1',
  });

  final String classId;
  final String className;
  final String defaultTerm;
  final Future<void> Function(List<StudentAttendance> attendanceList) onImportConfirmed;

  static Future<void> show(
    BuildContext context, {
    required String classId,
    required String className,
    required Future<void> Function(List<StudentAttendance> attendanceList) onImportConfirmed,
    String defaultTerm = 'Term 1',
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CsvAttendanceImportDialog(
        classId: classId,
        className: className,
        onImportConfirmed: onImportConfirmed,
        defaultTerm: defaultTerm,
      ),
    );
  }

  @override
  ConsumerState<CsvAttendanceImportDialog> createState() => _CsvAttendanceImportDialogState();
}

class _CsvAttendanceImportDialogState extends ConsumerState<CsvAttendanceImportDialog> {
  /// Starts as the header alone and is prefilled from the class's real roster
  /// once it loads. It used to ship five invented pupils ("Aamir Khan", …) as
  /// the worked example, which imported cleanly into nothing.
  final _csvController = TextEditingController(
    text: 'RollNo,StudentName,Date,Status,Term',
  );

  /// Prefill happens once; after that the field is the operator's to edit.
  bool _prefilled = false;

  late String _selectedTerm;
  List<CsvAttendanceRow> _parsedRows = [];
  bool _parsed = false;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    _selectedTerm = widget.defaultTerm;
  }

  @override
  void dispose() {
    _csvController.dispose();
    super.dispose();
  }

  void _parseCsv() {
    final lines = _csvController.text.trim().split('\n');
    final results = <CsvAttendanceRow>[];

    int lineNo = 0;
    for (final rawLine in lines) {
      lineNo++;
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      // Skip header row if starts with roll/student
      if (lineNo == 1 && (line.toLowerCase().startsWith('roll') || line.toLowerCase().startsWith('student'))) {
        continue;
      }

      final parts = line.split(',').map((e) => e.trim()).toList();
      if (parts.length < 3) {
        results.add(
          CsvAttendanceRow(
            lineNumber: lineNo,
            rollNo: parts.isNotEmpty ? parts[0] : '',
            studentName: parts.length > 1 ? parts[1] : 'Unknown',
            dateStr: '',
            status: 'unknown',
            term: _selectedTerm,
            isValid: false,
            errorMessage: 'Minimum 3 columns required (Roll, Name, Status)',
          ),
        );
        continue;
      }

      final roll = parts[0];
      final name = parts[1];
      String date = parts.length > 2 ? parts[2] : '';
      String statusStr = parts.length > 3 ? parts[3].toLowerCase() : parts[2].toLowerCase();
      if (parts.length >= 4 && DateTime.tryParse(parts[2]) != null) {
        date = parts[2];
        statusStr = parts[3].toLowerCase();
      } else {
        date = DateTime.now().toIso8601String().split('T').first;
      }

      final termStr = parts.length > 4 ? parts[4] : _selectedTerm;

      // Validate status
      String normalizedStatus = 'present';
      if (statusStr.contains('absent') || statusStr == 'a') {
        normalizedStatus = 'absent';
      } else if (statusStr.contains('leave') || statusStr == 'l') {
        normalizedStatus = 'leave';
      } else if (statusStr.contains('present') || statusStr == 'p') {
        normalizedStatus = 'present';
      } else {
        results.add(
          CsvAttendanceRow(
            lineNumber: lineNo,
            rollNo: roll,
            studentName: name,
            dateStr: date,
            status: statusStr,
            term: termStr,
            isValid: false,
            errorMessage: 'Invalid status: must be Present, Absent, or Leave',
          ),
        );
        continue;
      }

      results.add(
        CsvAttendanceRow(
          lineNumber: lineNo,
          rollNo: roll,
          studentName: name,
          dateStr: date,
          status: normalizedStatus,
          term: termStr,
          isValid: true,
        ),
      );
    }

    setState(() {
      _parsedRows = results;
      _parsed = true;
    });
  }

  Future<void> _confirmImport() async {
    final validRows = _parsedRows.where((r) => r.isValid).toList();
    if (validRows.isEmpty) {
      AppSnackbar.error(context, 'No valid rows to import.');
      return;
    }

    setState(() => _importing = true);
    try {
      // The class's real roster. This used to read the offline `seedRosters()`
      // map, and a row that matched nobody was given an invented `std-0N` id —
      // so importing a CSV wrote attendance against students who do not exist.
      final classRoster =
          await ref.read(cmrClassRosterProvider(widget.classId).future);

      final attendanceList = <StudentAttendance>[];
      final unmatched = <String>[];
      for (final row in validRows) {
        final matched = classRoster
            .where(
              (s) =>
                  s.name.toLowerCase() == row.studentName.toLowerCase() ||
                  (s.rollNo.isNotEmpty && s.rollNo == row.rollNo),
            )
            .firstOrNull;
        if (matched == null) {
          unmatched.add(row.studentName);
          continue;
        }
        attendanceList.add(
          StudentAttendance(
            studentId: matched.id,
            studentName: matched.name,
            rollNo: matched.rollNo,
            status: row.status,
          ),
        );
      }

      if (attendanceList.isEmpty) {
        if (!mounted) return;
        setState(() => _importing = false);
        AppSnackbar.error(
          context,
          'No row matched a student in this class. Check the names and roll '
          'numbers against the class roster.',
        );
        return;
      }

      await widget.onImportConfirmed(attendanceList);
      if (mounted && unmatched.isNotEmpty) {
        AppSnackbar.warning(
          context,
          '${unmatched.length} row(s) skipped — not on this class roster: '
          '${unmatched.take(3).join(', ')}'
          '${unmatched.length > 3 ? '…' : ''}',
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      AppSnackbar.success(context, 'Successfully imported ${attendanceList.length} attendance records via CSV!');
    } catch (e) {
      if (!mounted) return;
      setState(() => _importing = false);
      AppSnackbar.error(context, 'Import failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final validCount = _parsedRows.where((r) => r.isValid).length;
    final invalidCount = _parsedRows.length - validCount;

    // Give the operator this class's actual students to edit, marked present,
    // as soon as the roster arrives.
    final roster =
        ref.watch(cmrClassRosterProvider(widget.classId)).valueOrNull;
    if (!_prefilled && roster != null && roster.isNotEmpty) {
      _prefilled = true;
      final today = DateTime.now().toIso8601String().split('T').first;
      _csvController.text = [
        'RollNo,StudentName,Date,Status,Term',
        for (final s in roster)
          '${s.rollNo},${s.name},$today,present,$_selectedTerm',
      ].join('\n');
    }

    return Dialog(
      backgroundColor: t.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(t.radiusLg)),
      insetPadding: const EdgeInsets.all(24),
      child: Container(
        width: 700,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: t.royal.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(t.radiusSm),
                  ),
                  child: Icon(Icons.file_upload_rounded, color: t.royal, size: 22),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Import Attendance via CSV',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: t.text,
                      ),
                    ),
                    Text(
                      'Class: ${widget.className}',
                      style: TextStyle(fontSize: 13, color: t.gray),
                    ),
                  ],
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const Divider(height: 24),

            if (!_parsed) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Paste CSV rows below or edit sample format (RollNo, StudentName, Date, Status, Term):',
                      style: TextStyle(fontSize: 13, color: t.text),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 150,
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedTerm,
                      decoration: const InputDecoration(
                        labelText: 'Default Term',
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Term 1', child: Text('Term 1')),
                        DropdownMenuItem(value: 'Term 2', child: Text('Term 2')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedTerm = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _csvController,
                maxLines: 8,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'RollNo, StudentName, Date, Status, Term...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(t.radiusSm)),
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: AppButton(
                  onPressed: _parseCsv,
                  icon: Icons.analytics_rounded,
                  label: 'Parse & Validate CSV',
                ),
              ),
            ] else ...[
              // Preview & validation summary
              Row(
                children: [
                  StatusBadge('$validCount Valid Rows', tone: BadgeTone.success),
                  const SizedBox(width: 10),
                  if (invalidCount > 0) StatusBadge('$invalidCount Errors', tone: BadgeTone.danger),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => setState(() => _parsed = false),
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    label: const Text('Edit CSV Text'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: SingleChildScrollView(
                  child: Table(
                    columnWidths: const {
                      0: FixedColumnWidth(60),
                      1: FixedColumnWidth(60),
                      2: FlexColumnWidth(2),
                      3: FixedColumnWidth(100),
                      4: FixedColumnWidth(90),
                      5: FlexColumnWidth(2),
                    },
                    children: [
                      TableRow(
                        decoration: BoxDecoration(color: t.bg),
                        children: [
                          _cell('#', header: true, t: t),
                          _cell('Roll', header: true, t: t),
                          _cell('Student Name', header: true, t: t),
                          _cell('Date', header: true, t: t),
                          _cell('Status', header: true, t: t),
                          _cell('Validation', header: true, t: t),
                        ],
                      ),
                      for (final row in _parsedRows)
                        TableRow(
                          children: [
                            _cell(row.lineNumber.toString(), t: t),
                            _cell(row.rollNo, t: t),
                            _cell(row.studentName, t: t),
                            _cell(row.dateStr, t: t),
                            Padding(
                              padding: const EdgeInsets.all(6),
                              child: StatusBadge(
                                row.status.toUpperCase(),
                                tone: row.status == 'present'
                                    ? BadgeTone.success
                                    : (row.status == 'absent' ? BadgeTone.danger : BadgeTone.warning),
                              ),
                            ),
                            _cell(
                              row.isValid ? 'Valid' : (row.errorMessage ?? 'Error'),
                              t: t,
                              isError: !row.isValid,
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  AppButton(
                    onPressed: _importing || validCount == 0 ? null : _confirmImport,
                    icon: Icons.check_circle_rounded,
                    label: _importing ? 'Importing...' : 'Confirm & Import ($validCount)',
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _cell(String text, {required AppTokens t, bool header = false, bool isError = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: header ? FontWeight.w700 : FontWeight.normal,
          color: isError ? t.red : (header ? t.gray : t.text),
        ),
      ),
    );
  }
}
