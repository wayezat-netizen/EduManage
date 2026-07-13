import 'package:freezed_annotation/freezed_annotation.dart';

part 'academic_year.freezed.dart';
part 'academic_year.g.dart';

@freezed
class AcademicYear with _$AcademicYear {
  const factory AcademicYear({
    required String id,
    required String schoolId,
    required String name,
    DateTime? startDate,
    DateTime? endDate,
    @Default(false) bool isCurrent,
    required DateTime createdAt,
  }) = _AcademicYear;

  factory AcademicYear.fromJson(Map<String, dynamic> json) => AcademicYear(
        id: json['id'] as String,
        schoolId: json['school_id'] as String,
        name: json['name'] as String,
        startDate: json['start_date'] == null
            ? null
            : DateTime.parse(json['start_date'] as String),
        endDate: json['end_date'] == null
            ? null
            : DateTime.parse(json['end_date'] as String),
        isCurrent: json['is_current'] as bool? ?? false,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
