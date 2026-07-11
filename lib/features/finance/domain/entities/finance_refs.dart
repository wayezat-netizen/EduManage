/// Lightweight read-only references to a class and a student, used by the
/// Finance screens' pickers and work queues (New Classes / New Admission).
///
/// These are intentionally minimal projections — the authoritative Class and
/// Student entities live in Ayesha's School/Student modules. In Phase 2 the
/// finance directory repository maps `class_sections` / `students` rows into
/// these; for Phase 1 they are seeded locally so finance screens work without a
/// cross-module dependency (build_plan §4C integration note).
///
/// Pure Dart, freezed for value equality (so they work as dropdown values).
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'finance_refs.freezed.dart';

@freezed
class ClassRef with _$ClassRef {
  const factory ClassRef({
    required String id,
    required String name,
  }) = _ClassRef;
}

@freezed
class StudentRef with _$StudentRef {
  const factory StudentRef({
    required String id,
    required String name,
    required String className,
  }) = _StudentRef;
}
