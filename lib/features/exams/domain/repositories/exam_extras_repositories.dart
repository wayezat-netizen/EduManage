/// Repository interfaces for the Examination curriculum-specific structures
/// (audit §B.3/§B.8): academic calendar, subject catalog, Board groups/registry,
/// Cambridge enrollment, and the Junior enrichment logs. Phase-1 in-memory impls
/// live in `data/repositories/mock/in_memory_exam_extras.dart`.
library;

import 'dart:typed_data';

import '../entities/academic_calendar.dart';
import '../entities/board.dart';
import '../entities/enrichment.dart';
import '../entities/exam.dart';

abstract class AcademicCalendarRepository {
  Future<List<AcademicYear>> fetchYears();
  Future<void> addYear({
    required String label,
    required DateTime start,
    required DateTime end,
  });
  Future<List<Term>> fetchTerms();
  Future<void> addTerm({
    required String academicYearId,
    required String name,
    required DateTime start,
    required DateTime end,
    String? description,
  });
}

abstract class SubjectCatalogRepository {
  Future<List<ExamSubject>> fetchSubjects(String curriculumType);
  Future<void> addSubject({
    required String curriculumType,
    required String name,
    double maxMarks,
  });
}

abstract class BoardRepository {
  Future<List<BoardGroup>> fetchGroups();
  Future<void> addGroup({
    required String name,
    required String groupType,
    required String classType,
  });
  Future<void> toggleLock(String groupId);

  Future<List<BoardRegistryEntry>> fetchRegistry();

  /// Assign a student to a board group for a year. If the student was in a
  /// DIFFERENT group for that year, their entered marks for the year are
  /// deleted (audit §B.3 business rule) — signalled via [onGroupChanged].
  Future<void> registerStudent({
    required String studentId,
    required String studentName,
    required String boardGroupId,
    required String academicYearId,
    void Function()? onGroupChanged,
  });
}

abstract class CambridgeRepository {
  Future<List<CambridgeEnrollment>> fetchEnrollments();
  Future<void> enroll({
    required String studentId,
    required String studentName,
    required String subjectId,
    required String subjectName,
    required String classType,
    required String academicYearId,
  });
  Future<void> unenroll(String enrollmentId);
}

abstract class JuniorEnrichmentRepository {
  Future<List<MeritPoint>> fetchPoints();
  Future<void> addPoint({
    required String studentId,
    required String studentName,
    required String category,
    required int points,
    DateTime? date,
  });

  Future<List<ExtraClassSession>> fetchExtraClasses();
  Future<void> addExtraClass({
    required String teacherName,
    required String subject,
    required String classId,
    required String className,
    required DateTime date,
    required String topic,
    String? studentName,
    double? extraHours,
  });

  Future<List<SyllabusDocument>> fetchSyllabus();

  /// Stores the uploaded PDF and records it against the class. The title is
  /// the file's own name — the screen asks for a file, not a form.
  Future<void> addSyllabus({
    required String classId,
    required String className,
    required String fileName,
    required Uint8List fileBytes,
  });

  /// The bytes of a stored syllabus PDF, for opening or downloading it.
  Future<Uint8List> readSyllabus(SyllabusDocument doc);
}
