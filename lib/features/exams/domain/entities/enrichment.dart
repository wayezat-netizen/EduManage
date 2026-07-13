/// Curriculum-specific enrichment structures (audit §B.3 / §B.8):
///  • Cambridge [CambridgeEnrollment] — a genuine Student × Subject mapping
///    (richer than the flat class enrollment every other curriculum uses).
///  • Junior [MeritPoint] — merit/behaviour points, separate from marks.
///  • Junior [ExtraClassSession] — remedial/tutoring session log.
///  • Junior [SyllabusDocument] — a syllabus entry (metadata only in Phase 1;
///    real file storage lands with Supabase Storage in Phase 2).
///
/// Pure Dart: no Flutter, no Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'enrichment.freezed.dart';

@freezed
class CambridgeEnrollment with _$CambridgeEnrollment {
  const factory CambridgeEnrollment({
    required String id,
    required String studentId,
    required String studentName,
    required String subjectId,
    required String subjectName,
    required String classType,
    required String academicYearId,
  }) = _CambridgeEnrollment;
}

/// A single merit/behaviour point award (audit §B.8 "Point System").
@freezed
class MeritPoint with _$MeritPoint {
  const factory MeritPoint({
    required String id,
    required String studentId,
    required String studentName,
    required String category,
    required int points,
    required DateTime date,
    String? awardedBy,
  }) = _MeritPoint;
}

/// A logged remedial/extra class (audit §B.8 "Extra Classes").
@freezed
class ExtraClassSession with _$ExtraClassSession {
  const factory ExtraClassSession({
    required String id,
    required String teacherName,
    required String subject,
    required String classId,
    required String className,
    required DateTime date,
    required String topic,
  }) = _ExtraClassSession;
}

/// A syllabus entry for a class/subject (audit §B.8 "Syllabus").
@freezed
class SyllabusDocument with _$SyllabusDocument {
  const factory SyllabusDocument({
    required String id,
    required String classId,
    required String className,
    required String title,
    String? subjectName,
    String? description,
    required DateTime uploadDate,
  }) = _SyllabusDocument;
}

/// The fixed Junior point catalog (audit §B.8 sample values).
class PointCatalog {
  const PointCatalog._();
  static const entries = <({String category, int points})>[
    (category: 'Homework Done', points: 1),
    (category: 'Cleanliness (Weekly)', points: 5),
    (category: 'Honesty', points: 10),
    (category: 'Discipline', points: 5),
    (category: 'GAT 1st in Class', points: 20),
    (category: 'GAT 1st in Country', points: 50),
    (category: 'Late Homework', points: -1),
    (category: 'Misbehaviour', points: -5),
  ];
}
