/// Small presentation helpers for the Examination module.
library;

import '../../../core/constants/app_constants.dart';

/// The four curriculum systems, in display order (audit Part A.4).
const examCurricula = <String>[
  CurriculumType.junior,
  CurriculumType.middle,
  CurriculumType.board,
  CurriculumType.cambridge,
];

/// Human label for a `CurriculumType` value.
String curriculumLabel(String curriculumType) => switch (curriculumType) {
      CurriculumType.junior => 'Junior',
      CurriculumType.middle => 'Middle',
      CurriculumType.board => 'Board',
      CurriculumType.cambridge => 'Cambridge',
      _ => curriculumType,
    };

/// Formats a mark/total with no trailing decimals (e.g. `72`, `370`).
String formatMarks(double value) => value.toStringAsFixed(0);

/// Formats a percentage as `73%`.
String formatPercent(double pct) => '${pct.toStringAsFixed(0)}%';
