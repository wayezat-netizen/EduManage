/// A validated row from the campus enrolment CSV.
///
/// The source workbooks place a `Class …` heading before each Name/Father Name
/// table. The parser preserves that heading so the server, rather than a
/// browser-controlled value, decides the student's final roster section.
class StudentEnrollmentImportRow {
  const StudentEnrollmentImportRow({
    required this.classLabel,
    this.sectionLabel,
    required this.rollNumber,
    required this.fullName,
    required this.fatherName,
  });

  final String classLabel;
  /// Optional stream within a class, such as `A` in `Class IX A`.
  final String? sectionLabel;
  final int rollNumber;
  final String fullName;
  final String fatherName;

  Map<String, dynamic> toJson() => {
    'classLabel': classLabel,
    'sectionLabel': sectionLabel,
    'rollNumber': rollNumber,
    'fullName': fullName,
    'fatherName': fatherName,
  };
}

/// Summary returned by the server after an enrolment import.
class StudentEnrollmentImportResult {
  const StudentEnrollmentImportResult({
    required this.inserted,
    required this.skipped,
    required this.sectionCount,
  });

  final int inserted;
  final int skipped;
  final int sectionCount;

  factory StudentEnrollmentImportResult.fromJson(Map<String, dynamic> json) =>
      StudentEnrollmentImportResult(
        inserted: (json['inserted'] as num?)?.toInt() ?? 0,
        skipped: (json['skipped'] as num?)?.toInt() ?? 0,
        sectionCount: (json['sectionCount'] as num?)?.toInt() ?? 0,
      );
}
