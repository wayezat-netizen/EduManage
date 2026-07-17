/// Domain entity — a class/section a teacher can act on (mark attendance,
/// enter marks). Pure Dart: no Flutter, no Supabase.
///
/// Lives in the shared `attendance` feature because both the Teacher module
/// (class picker, dashboard) and future Admin views consume it — there is
/// exactly one [ClassInfo], never a per-module fork (build_plan §4A/§6).
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'class_info.freezed.dart';

@freezed
class ClassInfo with _$ClassInfo {
  const factory ClassInfo({
    required String id,
    required String name,
    required int studentCount,

    /// Curriculum track this class belongs to — one of `CurriculumType`
    /// (`junior` / `middle` / `board` / `cambridge`). Drives the four separate
    /// Examination systems (audit Part A.4). Defaults to `junior` so older
    /// construction sites keep compiling.
    @Default('junior') String curriculumType,
  }) = _ClassInfo;
}
