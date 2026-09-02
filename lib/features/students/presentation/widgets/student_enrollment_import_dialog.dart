library;

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../data/imports/student_enrollment_csv_parser.dart';
import '../../domain/entities/student_enrollment_import.dart';
import '../controllers/student_providers.dart';

/// Imports the campus workbook after it has been saved as a UTF-8 CSV.
///
/// The actual bulk write happens in an admin-only Supabase RPC; this widget
/// only picks, previews and validates the file, so no client can choose another
/// school.
Future<void> showStudentEnrollmentImportDialog(
  BuildContext context,
  WidgetRef ref,
) => showDialog<void>(
  context: context,
  builder: (_) => _StudentEnrollmentImportDialog(ref: ref),
);

class _StudentEnrollmentImportDialog extends StatefulWidget {
  const _StudentEnrollmentImportDialog({required this.ref});
  final WidgetRef ref;

  @override
  State<_StudentEnrollmentImportDialog> createState() =>
      _StudentEnrollmentImportDialogState();
}

class _StudentEnrollmentImportDialogState
    extends State<_StudentEnrollmentImportDialog> {
  final _parser = const StudentEnrollmentCsvParser();
  String _campus = 'Boys Campus';
  String? _fileName;
  List<StudentEnrollmentImportRow> _rows = const [];
  String? _error;
  bool _submitting = false;

  Future<void> _pick() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv'],
      withData: true,
    );
    if (picked == null) return;
    final file = picked.files.single;
    final bytes = file.bytes;
    if (bytes == null) {
      setState(() => _error = 'Could not read the selected CSV file.');
      return;
    }
    final rows = _parser.parse(utf8.decode(bytes, allowMalformed: true));
    setState(() {
      _fileName = file.name;
      _rows = rows;
      _error = rows.isEmpty
          ? 'No student rows found. Use the supplied Class / Name / Father Name layout.'
          : null;
    });
  }

  Future<void> _import() async {
    if (_rows.isEmpty) return;
    setState(() => _submitting = true);
    try {
      final result = await widget.ref.read(studentRepositoryProvider).importEnrollment(
        campus: _campus,
        rows: _rows,
      );
      widget.ref.invalidate(studentsProvider);
      widget.ref.invalidate(classesListProvider);
      widget.ref.invalidate(sectionsListProvider);
      widget.ref.invalidate(classSectionsProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
      AppSnackbar.success(
        context,
        '${result.inserted} students imported; ${result.skipped} already existed in ${result.sectionCount} sections.',
      );
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AlertDialog(
      title: const Text('Import campus enrolment'),
      content: SizedBox(
        width: 600,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'In Excel, open the workbook and use Save As → CSV UTF-8. '
                'The importer reads each CLASS heading with Name and Father Name.',
                style: TextStyle(color: t.gray, height: 1.4),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _campus,
                decoration: const InputDecoration(labelText: 'Campus'),
                items: const [
                  DropdownMenuItem(value: 'Boys Campus', child: Text('Boys Campus')),
                  DropdownMenuItem(value: 'Girls Campus', child: Text('Girls Campus')),
                ],
                onChanged: _submitting ? null : (value) => setState(() => _campus = value!),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _submitting ? null : _pick,
                icon: const Icon(Icons.upload_file_rounded),
                label: Text(_fileName == null ? 'Choose CSV file' : 'Change $_fileName'),
              ),
              if (_rows.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('${_rows.length} students ready to import',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ..._rows.take(5).map((row) => Text(
                  '${row.classLabel}${row.sectionLabel == null ? '' : ' ${row.sectionLabel}'} · #${row.rollNumber} · ${row.fullName} · ${row.fatherName}',
                  overflow: TextOverflow.ellipsis,
                )),
                if (_rows.length > 5) Text('…and ${_rows.length - 5} more'),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: t.red)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _submitting || _rows.isEmpty ? null : _import,
          icon: _submitting
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.cloud_upload_rounded),
          label: const Text('Import to Supabase'),
        ),
      ],
    );
  }
}
