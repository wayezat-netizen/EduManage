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
    String? studentName,
    double? extraHours,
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

    /// The uploaded PDF: its original name, and the path it holds in the
    /// documents storage bucket. Null for entries created before uploads.
    String? fileName,
    String? filePath,
    required DateTime uploadDate,
  }) = _SyllabusDocument;
}

/// The fixed Junior point catalog (audit §B.8 sample values).
class PointCatalog {
  const PointCatalog._();
  static const entries = <({String category, int points})>[
    (category: 'Homework Done', points: 5),
    (category: 'Project Done', points: 10),
    (category: 'H.W Done', points: 1),
    (category: 'H.W Done Well', points: 5),
    (category: 'Project Done Well', points: 5),
    (category: 'Project Position', points: 10),
    (category: 'GAT 3rd at School', points: 5),
    (category: 'GAT 2nd in School', points: 7),
    (category: 'GAT 1st in School', points: 10),
    (category: 'GAT 3rd in Country', points: 30),
    (category: 'GAT 2nd in Country', points: 40),
    (category: 'GAT 1st in Country', points: 50),
    (category: 'Math on Line (80 above)', points: 5),
    (category: 'Math on Line 3rd in Country', points: 30),
    (category: 'Math on Line 2nd in Country', points: 40),
    (category: 'Math on Line 1st in Country', points: 50),
    (category: 'My Performance 1st Position', points: 5),
    (category: 'Monthly Reading 3rd', points: 10),
    (category: 'Monthly Reading 2nd', points: 20),
    (category: 'Monthly Reading 1st', points: 30),
  ];
}
