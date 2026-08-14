import 'package:freezed_annotation/freezed_annotation.dart';

part 'teacher_remark.freezed.dart';
part 'teacher_remark.g.dart';

@freezed
class TeacherRemark with _$TeacherRemark {
  const factory TeacherRemark({
    required String id,
    required String studentId,
    required String studentName,
    required String classId,
    required String className,
    required String periodName, // e.g. "August 2026", "Term 1", "Term 2"
    required String remarks,
    @Default('Good') String academicProgress, // Excellent, Good, Average, Needs Improvement
    String? conduct,
    String? teacherName,
    DateTime? updatedAt,
  }) = _TeacherRemark;

  factory TeacherRemark.fromJson(Map<String, dynamic> json) =>
      _$TeacherRemarkFromJson(json);
}
