/// Board (SSC/HSSC) exam structures (audit §B.3). A [BoardGroup] is a curriculum
/// stream (BIOLOGY, PRE-MEDICAL, …) tied to a Class Type (SSC 9 … HSSC 2); a
/// [BoardRegistryEntry] assigns a student into a group for an academic year.
/// Reassigning a student's group deletes their entered marks for that year — a
/// real business rule the repository enforces.
///
/// Pure Dart: no Flutter, no Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'board.freezed.dart';

/// Board curriculum streams (audit §B.3).
class BoardGroupType {
  const BoardGroupType._();
  static const values = <String>[
    'BIOLOGY',
    'PRE-MEDICAL',
    'PRE-ENGINEERING',
    'ICS-STATS',
    'ICS-PHY',
    'COMPUTER',
  ];
}

/// Board class types (audit §B.3).
class BoardClassType {
  const BoardClassType._();
  static const values = <String>['SSC 9', 'SSC 10', 'HSSC 1', 'HSSC 2'];
}

/// Board exam types (audit §B.3).
class BoardExamType {
  const BoardExamType._();
  static const values = <String>[
    'Assessment',
    'Grand',
    'Send Up',
    'Week',
    'Pre Board',
  ];
}

@freezed
class BoardGroup with _$BoardGroup {
  const factory BoardGroup({
    required String id,
    required String schoolId,
    required String name,
    required String groupType,
    required String classType,
    @Default(false) bool locked,
  }) = _BoardGroup;
}

@freezed
class BoardRegistryEntry with _$BoardRegistryEntry {
  const factory BoardRegistryEntry({
    required String id,
    required String studentId,
    required String studentName,
    required String boardGroupId,
    required String academicYearId,
  }) = _BoardRegistryEntry;
}
