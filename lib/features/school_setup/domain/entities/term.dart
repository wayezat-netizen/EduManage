import 'package:freezed_annotation/freezed_annotation.dart';

part 'term.freezed.dart';
part 'term.g.dart';

@freezed
class Term with _$Term {
  const factory Term({
    required String id,
    required String schoolId,
    required String academicYearId,
    String? academicYearName,
    required String name,
    DateTime? startDate,
    DateTime? endDate,
    required DateTime createdAt,
  }) = _Term;

  factory Term.fromJson(Map<String, dynamic> json) => Term(
        id: json['id'] as String,
        schoolId: json['school_id'] as String,
        academicYearId: json['academic_year_id'] as String,
        academicYearName: (json['academic_years'] as Map<String, dynamic>?)?['name']
            as String?,
        name: json['name'] as String,
        startDate: json['start_date'] == null
            ? null
            : DateTime.parse(json['start_date'] as String),
        endDate: json['end_date'] == null
            ? null
            : DateTime.parse(json['end_date'] as String),
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
