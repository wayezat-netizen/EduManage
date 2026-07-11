/// Domain entity — one student's mark in one subject of one exam. Null
/// [marksObtained] means "not entered yet" (the marks-entry grid starts blank).
///
/// Pure Dart: no Flutter, no Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'mark.freezed.dart';

@freezed
class Mark with _$Mark {
  const factory Mark({
    required String examId,
    required String studentId,
    required String studentName,
    required String subjectId,
    double? marksObtained,
  }) = _Mark;
}
