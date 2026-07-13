import 'package:freezed_annotation/freezed_annotation.dart';

part 'school_class.freezed.dart';
part 'school_class.g.dart';

@freezed
class SchoolClass with _$SchoolClass {
  const factory SchoolClass({
    required String id,
    required String sectionId,
    required String name,
    @Default(0) int studentCount,
    String? sectionName,
    String? classType,
    String? teacherId,
    String? teacherName,
    int? totalWeekDays,
    int? capacity,
    String? description,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _SchoolClass;

  factory SchoolClass.fromJson(Map<String, dynamic> json) => SchoolClass(
        id: json['id'] as String,
        sectionId: json['section_id'] as String,
        name: json['name'] as String,
        studentCount: (json['student_count'] as num?)?.toInt() ?? 0,
        sectionName:
            (json['sections'] as Map<String, dynamic>?)?['name'] as String?,
        classType: json['class_type'] as String?,
        teacherId: json['teacher_id'] as String?,
        teacherName:
            (json['staff'] as Map<String, dynamic>?)?['full_name'] as String?,
        totalWeekDays: (json['total_week_days'] as num?)?.toInt(),
        capacity: (json['capacity'] as num?)?.toInt(),
        description: json['description'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );
}