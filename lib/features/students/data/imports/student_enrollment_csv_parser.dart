/// Parser for the school's existing enrolment export.
///
/// Accepted format is the CSV Excel produces from the supplied workbook:
/// `CLASS VI` heading, `S.NO,NAME,FATHER NAME` header, then student rows.
/// It also accepts a simple normalized header: `class,roll_no,name,father_name`.
library;

import '../../domain/entities/student_enrollment_import.dart';

class StudentEnrollmentCsvParser {
  const StudentEnrollmentCsvParser();

  List<StudentEnrollmentImportRow> parse(String source) {
    final rows = _readCsv(source);
    final imported = <StudentEnrollmentImportRow>[];
    _ClassHeading? currentClass;
    var normalizedHeader = false;

    for (final raw in rows) {
      final row = raw.map((cell) => cell.trim()).toList();
      if (row.every((cell) => cell.isEmpty)) continue;
      final first = row.first;
      final detectedClass = _classHeading(first);
      // A normalized CSV can have `Class 8` in its first data column. Only a
      // one-cell row is a workbook's class-heading row.
      if (detectedClass != null && row.skip(1).every((cell) => cell.isEmpty)) {
        currentClass = detectedClass;
        normalizedHeader = false;
        continue;
      }

      final keys = row.map(_key).toList();
      if (keys.contains('class') && keys.any((k) => k == 'name' || k == 'studentname')) {
        normalizedHeader = true;
        continue;
      }
      if (keys.any((k) => k == 'name' || k == 'studentname') &&
          keys.any((k) => k.contains('father') || k.contains('guardian'))) {
        continue;
      }

      if (normalizedHeader && row.length >= 4) {
        final roll = int.tryParse(row[1]);
        if (roll != null && row[0].isNotEmpty && row[2].isNotEmpty) {
          imported.add(StudentEnrollmentImportRow(
            classLabel: _classHeading(row[0])?.grade ?? _canonicalClass(row[0]),
            sectionLabel: _classHeading(row[0])?.section,
            rollNumber: roll,
            fullName: row[2],
            fatherName: row[3],
          ));
        }
        continue;
      }

      final roll = int.tryParse(first);
      if (roll != null && currentClass != null && row.length >= 2 && row[1].isNotEmpty) {
        imported.add(StudentEnrollmentImportRow(
            classLabel: currentClass.grade,
            sectionLabel: currentClass.section,
          rollNumber: roll,
          fullName: row[1],
          fatherName: row.length > 2 ? row[2] : '',
        ));
      }
    }
    return imported;
  }

  _ClassHeading? _classHeading(String value) {
    final normalized = value.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (!RegExp(r'^(class|grade)\s+', caseSensitive: false).hasMatch(normalized)) {
      return null;
    }
    final remainder = normalized
        .replaceFirst(RegExp(r'^(class|grade)\s+', caseSensitive: false), '')
        .trim();
    final match = RegExp(r'^(I|II|III|IV|V|VI|VII|VIII|IX|X|XI|XII|\d+)(?:\s+(.+))?$',
            caseSensitive: false)
        .firstMatch(remainder);
    if (match == null) return null;
    final section = match.group(2)?.trim();
    return _ClassHeading(
      grade: _canonicalClass('Class ${match.group(1)!}'),
      section: section == null || section.isEmpty ? null : section.toUpperCase(),
    );
  }

  String _canonicalClass(String value) {
    final token = value
        .replaceFirst(RegExp(r'^(class|grade)\s+', caseSensitive: false), '')
        .trim()
        .toUpperCase();
    final roman = <String, int>{
      'I': 1, 'II': 2, 'III': 3, 'IV': 4, 'V': 5, 'VI': 6,
      'VII': 7, 'VIII': 8, 'IX': 9, 'X': 10, 'XI': 11, 'XII': 12,
    };
    final number = int.tryParse(token) ?? roman[token];
    return number == null ? value.trim() : 'Class $number';
  }

  String _key(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');

  List<List<String>> _readCsv(String input) {
    final result = <List<String>>[];
    var row = <String>[];
    var field = StringBuffer();
    var quoted = false;
    for (var i = 0; i < input.length; i++) {
      final char = input[i];
      if (char == '"') {
        if (quoted && i + 1 < input.length && input[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          quoted = !quoted;
        }
      } else if (char == ',' && !quoted) {
        row.add(field.toString());
        field = StringBuffer();
      } else if ((char == '\n' || char == '\r') && !quoted) {
        if (char == '\r' && i + 1 < input.length && input[i + 1] == '\n') i++;
        row.add(field.toString());
        result.add(row);
        row = <String>[];
        field = StringBuffer();
      } else {
        field.write(char);
      }
    }
    if (field.length > 0 || row.isNotEmpty) {
      row.add(field.toString());
      result.add(row);
    }
    return result;
  }
}

class _ClassHeading {
  const _ClassHeading({required this.grade, required this.section});

  final String grade;
  final String? section;
}
