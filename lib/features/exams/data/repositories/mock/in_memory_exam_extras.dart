/// Phase-1 in-memory implementations of the Examination extras repositories,
/// with their seed data. Derived from the shared roster where student/class
/// references are needed, so Board registry / Cambridge enrollment reference the
/// SAME students as everywhere else. Swapped for Supabase in Phase 2.
library;

import 'dart:typed_data';

import '../../../../../core/constants/app_constants.dart';
import '../../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../../domain/entities/academic_calendar.dart';
import '../../../domain/entities/board.dart';
import '../../../domain/entities/enrichment.dart';
import '../../../domain/entities/exam.dart';
import '../../../domain/repositories/exam_extras_repositories.dart';
import 'mock_exam_data.dart';

const _schoolId = 'demo-school';

// ── Academic calendar ────────────────────────────────────────────────────────

class InMemoryAcademicCalendarRepository implements AcademicCalendarRepository {
  final List<AcademicYear> _years = [
    AcademicYear(
      id: 'ay-2026-27',
      schoolId: _schoolId,
      label: '2026–2027',
      startDate: DateTime(2026, 8),
      endDate: DateTime(2027, 6),
      current: true,
    ),
    AcademicYear(
      id: 'ay-2025-26',
      schoolId: _schoolId,
      label: '2025–2026',
      startDate: DateTime(2025, 8),
      endDate: DateTime(2026, 6),
    ),
    AcademicYear(
      id: 'ay-2024-25',
      schoolId: _schoolId,
      label: '2024–2025',
      startDate: DateTime(2024, 8),
      endDate: DateTime(2025, 6),
    ),
  ];

  final List<Term> _terms = [
    Term(
      id: 'term-1',
      academicYearId: 'ay-2026-27',
      name: 'First Term (Mid Term 2026-27)',
      startDate: DateTime(2026, 8),
      endDate: DateTime(2026, 12),
    ),
    Term(
      id: 'term-final',
      academicYearId: 'ay-2026-27',
      name: 'Annual term (Final Term 2026-27)',
      startDate: DateTime(2027, 1),
      endDate: DateTime(2027, 6),
    ),
    Term(
      id: 'term-1-25',
      academicYearId: 'ay-2025-26',
      name: 'Term 1 (25-26)',
      startDate: DateTime(2025, 8),
      endDate: DateTime(2025, 11),
    ),
    Term(
      id: 'term-final-25',
      academicYearId: 'ay-2025-26',
      name: 'Final Term (25-26)',
      startDate: DateTime(2026, 4),
      endDate: DateTime(2026, 6),
    ),
  ];

  var _seq = 0;

  @override
  Future<List<AcademicYear>> fetchYears() async => List.unmodifiable(_years);

  @override
  Future<void> addYear({
    required String label,
    required DateTime start,
    required DateTime end,
  }) async {
    _years.add(
      AcademicYear(
        id: 'ay-${++_seq}',
        schoolId: _schoolId,
        label: label,
        startDate: start,
        endDate: end,
      ),
    );
  }

  @override
  Future<List<Term>> fetchTerms() async => List.unmodifiable(_terms);

  @override
  Future<void> addTerm({
    required String academicYearId,
    required String name,
    required DateTime start,
    required DateTime end,
    String? description,
  }) async {
    _terms.add(
      Term(
        id: 'term-${++_seq}',
        academicYearId: academicYearId,
        name: name,
        startDate: start,
        endDate: end,
        description: description,
      ),
    );
  }
}

// ── Subject catalog ──────────────────────────────────────────────────────────

class InMemorySubjectCatalogRepository implements SubjectCatalogRepository {
  final Map<String, List<ExamSubject>> _byCurriculum = {
    for (final c in [
      CurriculumType.junior,
      CurriculumType.middle,
      CurriculumType.board,
      CurriculumType.cambridge,
    ])
      c: [...seedSubjects(c)],
  };
  var _seq = 0;

  @override
  Future<List<ExamSubject>> fetchSubjects(String curriculumType) async =>
      List.unmodifiable(_byCurriculum[curriculumType] ?? const []);

  @override
  Future<void> addSubject({
    required String curriculumType,
    required String name,
    double maxMarks = 100,
  }) async {
    (_byCurriculum[curriculumType] ??= []).add(
      ExamSubject(
        subjectId: 'subj-${++_seq}',
        subjectName: name,
        maxMarks: maxMarks,
      ),
    );
  }
}

// ── Board ────────────────────────────────────────────────────────────────────

class InMemoryBoardRepository implements BoardRepository {
  final List<BoardGroup> _groups = [
    const BoardGroup(
      id: 'bg-01',
      schoolId: _schoolId,
      name: 'Pre-Medical A',
      groupType: 'PRE-MEDICAL',
      classType: 'SSC 9',
    ),
    const BoardGroup(
      id: 'bg-02',
      schoolId: _schoolId,
      name: 'Pre-Engineering A',
      groupType: 'PRE-ENGINEERING',
      classType: 'SSC 10',
    ),
    const BoardGroup(
      id: 'bg-03',
      schoolId: _schoolId,
      name: 'Computer A',
      groupType: 'COMPUTER',
      classType: 'SSC 9',
    ),
  ];

  final List<BoardRegistryEntry> _registry = [];
  var _seq = 0;

  @override
  Future<List<BoardGroup>> fetchGroups() async => List.unmodifiable(_groups);

  @override
  Future<void> addGroup({
    required String name,
    required String groupType,
    required String classType,
  }) async {
    _groups.add(
      BoardGroup(
        id: 'bg-${++_seq}',
        schoolId: _schoolId,
        name: name,
        groupType: groupType,
        classType: classType,
      ),
    );
  }

  @override
  Future<void> toggleLock(String groupId) async {
    final i = _groups.indexWhere((g) => g.id == groupId);
    if (i == -1) return;
    _groups[i] = _groups[i].copyWith(locked: !_groups[i].locked);
  }

  @override
  Future<List<BoardRegistryEntry>> fetchRegistry() async =>
      List.unmodifiable(_registry);

  @override
  Future<void> registerStudent({
    required String studentId,
    required String studentName,
    required String boardGroupId,
    required String academicYearId,
    void Function()? onGroupChanged,
  }) async {
    final existing = _registry.indexWhere(
      (e) => e.studentId == studentId && e.academicYearId == academicYearId,
    );
    if (existing != -1) {
      if (_registry[existing].boardGroupId != boardGroupId) {
        // Group changed for this year → prior marks would be deleted.
        onGroupChanged?.call();
      }
      _registry[existing] = _registry[existing].copyWith(
        boardGroupId: boardGroupId,
      );
      return;
    }
    _registry.add(
      BoardRegistryEntry(
        id: 'reg-${++_seq}',
        studentId: studentId,
        studentName: studentName,
        boardGroupId: boardGroupId,
        academicYearId: academicYearId,
      ),
    );
  }
}

// ── Cambridge ────────────────────────────────────────────────────────────────

class InMemoryCambridgeRepository implements CambridgeRepository {
  final List<CambridgeEnrollment> _enrollments = [];
  var _seq = 0;

  @override
  Future<List<CambridgeEnrollment>> fetchEnrollments() async =>
      List.unmodifiable(_enrollments);

  @override
  Future<void> enroll({
    required String studentId,
    required String studentName,
    required String subjectId,
    required String subjectName,
    required String classType,
    required String academicYearId,
  }) async {
    final dupe = _enrollments.any(
      (e) =>
          e.studentId == studentId &&
          e.subjectId == subjectId &&
          e.academicYearId == academicYearId,
    );
    if (dupe) return;
    _enrollments.add(
      CambridgeEnrollment(
        id: 'ce-${++_seq}',
        studentId: studentId,
        studentName: studentName,
        subjectId: subjectId,
        subjectName: subjectName,
        classType: classType,
        academicYearId: academicYearId,
      ),
    );
  }

  @override
  Future<void> unenroll(String enrollmentId) async {
    _enrollments.removeWhere((e) => e.id == enrollmentId);
  }
}

// ── Junior enrichment ────────────────────────────────────────────────────────

class InMemoryJuniorEnrichmentRepository implements JuniorEnrichmentRepository {
  InMemoryJuniorEnrichmentRepository() {
    // Seed a couple of point awards + one syllabus row for the first junior
    // roster student, so the pages are demoable.
    final juniorClass = roster.seedClasses.firstWhere(
      (c) => c.curriculumType == CurriculumType.junior,
    );
    final first = roster.seedRosters()[juniorClass.id]?.first;
    if (first != null) {
      _points.add(
        MeritPoint(
          id: 'mp-seed-1',
          studentId: first.studentId,
          studentName: first.studentName,
          category: 'Homework Done',
          points: 1,
          date: DateTime(2026, 5, 2),
        ),
      );
      _syllabus.add(
        SyllabusDocument(
          id: 'syl-seed-1',
          classId: juniorClass.id,
          className: juniorClass.name,
          title: 'Term 1 Syllabus',
          subjectName: 'Mathematics',
          uploadDate: DateTime(2025, 9),
        ),
      );
    }
  }

  final List<MeritPoint> _points = [];
  final List<ExtraClassSession> _extra = [];
  final List<SyllabusDocument> _syllabus = [];
  var _seq = 0;

  @override
  Future<List<MeritPoint>> fetchPoints() async => List.unmodifiable(_points);

  @override
  Future<void> addPoint({
    required String studentId,
    required String studentName,
    required String category,
    required int points,
    DateTime? date,
  }) async {
    _points.add(
      MeritPoint(
        id: 'mp-${++_seq}',
        studentId: studentId,
        studentName: studentName,
        category: category,
        points: points,
        date: date ?? DateTime.now(),
      ),
    );
  }

  @override
  Future<List<ExtraClassSession>> fetchExtraClasses() async =>
      List.unmodifiable(_extra);

  @override
  Future<void> addExtraClass({
    required String teacherName,
    required String subject,
    required String classId,
    required String className,
    required DateTime date,
    required String topic,
    String? studentName,
    double? extraHours,
  }) async {
    _extra.add(
      ExtraClassSession(
        id: 'ec-${++_seq}',
        teacherName: teacherName,
        subject: subject,
        classId: classId,
        className: className,
        date: date,
        topic: topic,
        studentName: studentName,
        extraHours: extraHours,
      ),
    );
  }

  @override
  Future<List<SyllabusDocument>> fetchSyllabus() async =>
      List.unmodifiable(_syllabus);


  /// Offline the file has nowhere durable to live, so the bytes are held in
  /// memory for this session and the record points at them by id.
  final Map<String, Uint8List> _syllabusFiles = {};

  @override
  Future<void> addSyllabus({
    required String classId,
    required String className,
    required String fileName,
    required Uint8List fileBytes,
  }) async {
    final id = 'syl-${++_seq}';
    _syllabusFiles[id] = fileBytes;
    _syllabus.add(
      SyllabusDocument(
        id: id,
        classId: classId,
        className: className,
        title: fileName,
        fileName: fileName,
        filePath: id,
        uploadDate: DateTime.now(),
      ),
    );
  }

  @override
  Future<Uint8List> readSyllabus(SyllabusDocument doc) async {
    final bytes = _syllabusFiles[doc.id];
    if (bytes == null) {
      throw StateError('This syllabus file is not available offline.');
    }
    return bytes;
  }
}
