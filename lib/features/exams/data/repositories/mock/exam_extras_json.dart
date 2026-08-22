/// Hand-written JSON mappers for the Examination extras entities.
///
/// The entities are freezed without `json_serializable` (this project takes no
/// codegen dependency for serialisation — see `subject_json.dart` for the same
/// convention), so the offline stores need these to persist through
/// [JsonBoxStore].
///
/// They exist because those stores were pure in-memory lists: a board group an
/// admin created, a student registered for the board, a Cambridge enrolment, a
/// merit point awarded or an extra class logged all vanished on the next
/// refresh, and were invisible to every other screen in the meantime.
library;

import '../../../domain/entities/board.dart';
import '../../../domain/entities/enrichment.dart';
import '../../../domain/entities/exam.dart';

// ── Board ────────────────────────────────────────────────────────────────────

Map<String, dynamic> boardGroupToJson(BoardGroup g) => {
  'id': g.id,
  'school_id': g.schoolId,
  'name': g.name,
  'group_type': g.groupType,
  'class_type': g.classType,
  'locked': g.locked,
};

BoardGroup boardGroupFromJson(Map<String, dynamic> j) => BoardGroup(
  id: j['id'] as String,
  schoolId: j['school_id'] as String? ?? '',
  name: j['name'] as String? ?? '',
  groupType: j['group_type'] as String? ?? '',
  classType: j['class_type'] as String? ?? '',
  locked: j['locked'] as bool? ?? false,
);

Map<String, dynamic> boardRegistryToJson(BoardRegistryEntry e) => {
  'id': e.id,
  'student_id': e.studentId,
  'student_name': e.studentName,
  'board_group_id': e.boardGroupId,
  'academic_year_id': e.academicYearId,
};

BoardRegistryEntry boardRegistryFromJson(Map<String, dynamic> j) =>
    BoardRegistryEntry(
      id: j['id'] as String,
      studentId: j['student_id'] as String? ?? '',
      studentName: j['student_name'] as String? ?? '',
      boardGroupId: j['board_group_id'] as String? ?? '',
      academicYearId: j['academic_year_id'] as String? ?? '',
    );

// ── Cambridge ────────────────────────────────────────────────────────────────

Map<String, dynamic> cambridgeEnrollmentToJson(CambridgeEnrollment e) => {
  'id': e.id,
  'student_id': e.studentId,
  'student_name': e.studentName,
  'subject_id': e.subjectId,
  'subject_name': e.subjectName,
  'class_type': e.classType,
  'academic_year_id': e.academicYearId,
};

CambridgeEnrollment cambridgeEnrollmentFromJson(Map<String, dynamic> j) =>
    CambridgeEnrollment(
      id: j['id'] as String,
      studentId: j['student_id'] as String? ?? '',
      studentName: j['student_name'] as String? ?? '',
      subjectId: j['subject_id'] as String? ?? '',
      subjectName: j['subject_name'] as String? ?? '',
      classType: j['class_type'] as String? ?? '',
      academicYearId: j['academic_year_id'] as String? ?? '',
    );

// ── Junior enrichment ────────────────────────────────────────────────────────

Map<String, dynamic> meritPointToJson(MeritPoint p) => {
  'id': p.id,
  'student_id': p.studentId,
  'student_name': p.studentName,
  'category': p.category,
  'points': p.points,
  'date': p.date.toIso8601String(),
  'awarded_by': p.awardedBy,
};

MeritPoint meritPointFromJson(Map<String, dynamic> j) => MeritPoint(
  id: j['id'] as String,
  studentId: j['student_id'] as String? ?? '',
  studentName: j['student_name'] as String? ?? '',
  category: j['category'] as String? ?? '',
  points: (j['points'] as num?)?.toInt() ?? 0,
  date: DateTime.tryParse('${j['date']}') ?? DateTime.now(),
  awardedBy: j['awarded_by'] as String?,
);

Map<String, dynamic> extraClassToJson(ExtraClassSession s) => {
  'id': s.id,
  'teacher_name': s.teacherName,
  'subject': s.subject,
  'class_id': s.classId,
  'class_name': s.className,
  'date': s.date.toIso8601String(),
  'topic': s.topic,
  'student_name': s.studentName,
  'extra_hours': s.extraHours,
};

ExtraClassSession extraClassFromJson(Map<String, dynamic> j) =>
    ExtraClassSession(
      id: j['id'] as String,
      teacherName: j['teacher_name'] as String? ?? '',
      subject: j['subject'] as String? ?? '',
      classId: j['class_id'] as String? ?? '',
      className: j['class_name'] as String? ?? '',
      date: DateTime.tryParse('${j['date']}') ?? DateTime.now(),
      topic: j['topic'] as String? ?? '',
      studentName: j['student_name'] as String?,
      extraHours: (j['extra_hours'] as num?)?.toDouble(),
    );

Map<String, dynamic> syllabusToJson(SyllabusDocument d) => {
  'id': d.id,
  'class_id': d.classId,
  'class_name': d.className,
  'title': d.title,
  'subject_name': d.subjectName,
  'description': d.description,
  'file_name': d.fileName,
  'file_path': d.filePath,
  'upload_date': d.uploadDate.toIso8601String(),
};

SyllabusDocument syllabusFromJson(Map<String, dynamic> j) => SyllabusDocument(
  id: j['id'] as String,
  classId: j['class_id'] as String? ?? '',
  className: j['class_name'] as String? ?? '',
  title: j['title'] as String? ?? '',
  subjectName: j['subject_name'] as String?,
  description: j['description'] as String?,
  fileName: j['file_name'] as String?,
  filePath: j['file_path'] as String?,
  uploadDate: DateTime.tryParse('${j['upload_date']}') ?? DateTime.now(),
);

// ── Exam subject catalogue ───────────────────────────────────────────────────

/// The catalogue is stored one list per curriculum, keyed by the curriculum id.
Map<String, dynamic> examSubjectToJson(ExamSubject s) => {
  'subject_id': s.subjectId,
  'subject_name': s.subjectName,
  'max_marks': s.maxMarks,
};

ExamSubject examSubjectFromJson(Map<String, dynamic> j) => ExamSubject(
  subjectId: j['subject_id'] as String? ?? '',
  subjectName: j['subject_name'] as String? ?? '',
  maxMarks: (j['max_marks'] as num?)?.toDouble() ?? 100,
);
