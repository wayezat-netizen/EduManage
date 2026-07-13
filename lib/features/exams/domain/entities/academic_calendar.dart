/// Academic Year + Term (audit §B.3). Terms are school-wide (never per-class)
/// and gate the whole examination pipeline: "Start Term Examination" for a term
/// is what generates the downstream exam rows. An [AcademicYear] is the
/// container; a [Term] belongs to one year.
///
/// Pure Dart: no Flutter, no Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'academic_calendar.freezed.dart';

@freezed
class AcademicYear with _$AcademicYear {
  const factory AcademicYear({
    required String id,
    required String schoolId,
    required String label,
    required DateTime startDate,
    required DateTime endDate,
    @Default(false) bool current,
  }) = _AcademicYear;
}

@freezed
class Term with _$Term {
  const factory Term({
    required String id,
    required String academicYearId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    String? description,
  }) = _Term;
}
