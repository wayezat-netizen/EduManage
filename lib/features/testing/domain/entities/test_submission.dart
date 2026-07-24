/// Plain Dart model (no Freezed -> no codegen) for one test file a student
/// submitted for a teacher to grade. File bytes are kept in-memory for
/// Phase-1 (mock); Phase-2-Supabase swaps this for Storage URLs only â€”
/// nothing else changes.
library;

import 'dart:typed_data';

class TestSubmission {
  final String id;
  final String studentId;
  final String studentName;
  final String classId;
  final String className;
  final String subjectName;
  final String fileName;
  final Uint8List? fileBytes;
  final DateTime submittedAt;
  final String status; // 'submitted' | 'graded'
  final double? marksObtained;
  final double maxMarks;
  final String? remarks;
  final DateTime? gradedAt;

  const TestSubmission({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.classId,
    required this.className,
    required this.subjectName,
    required this.fileName,
    this.fileBytes,
    required this.submittedAt,
    this.status = 'submitted',
    this.marksObtained,
    this.maxMarks = 100,
    this.remarks,
    this.gradedAt,
  });

  TestSubmission copyWith({
    String? status,
    double? marksObtained,
    String? remarks,
    DateTime? gradedAt,
  }) {
    return TestSubmission(
      id: id,
      studentId: studentId,
      studentName: studentName,
      classId: classId,
      className: className,
      subjectName: subjectName,
      fileName: fileName,
      fileBytes: fileBytes,
      submittedAt: submittedAt,
      status: status ?? this.status,
      marksObtained: marksObtained ?? this.marksObtained,
      maxMarks: maxMarks,
      remarks: remarks ?? this.remarks,
      gradedAt: gradedAt ?? this.gradedAt,
    );
  }
}
