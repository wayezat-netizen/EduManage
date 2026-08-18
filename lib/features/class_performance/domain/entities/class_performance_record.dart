/// One subject result in the monthly class-performance report.
///
/// The report is deliberately row-shaped in the domain layer. Presentation
/// pivots it into the familiar spreadsheet-style subject columns, which keeps
/// the database query and CSV export straightforward.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'class_performance_record.freezed.dart';

@freezed
class ClassPerformanceRecord with _$ClassPerformanceRecord {
  const factory ClassPerformanceRecord({
    required String studentId,
    required String rollNo,
    required String studentName,
    required String curriculumType,
    required String subjectId,
    required String subjectName,
    double? marksObtained,
    required double maxMarks,
    required int monthlyAbsentDays,
    required int termAbsentDays,
  }) = _ClassPerformanceRecord;
}
