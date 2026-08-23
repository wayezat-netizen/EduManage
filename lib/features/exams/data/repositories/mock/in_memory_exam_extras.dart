/// Phase-1 in-memory implementations of the Examination extras repositories,
/// with their seed data. Derived from the shared roster where student/class
/// references are needed, so Board registry / Cambridge enrollment reference the
/// SAME students as everywhere else. Swapped for Supabase in Phase 2.
library;

import 'dart:typed_data';

import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../domain/entities/academic_calendar.dart';
import '../../../domain/entities/board.dart';
import '../../../domain/entities/enrichment.dart';
import '../../../domain/entities/exam.dart';
import '../../../domain/repositories/exam_extras_repositories.dart';
import 'exam_extras_json.dart';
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

/// The per-curriculum exam subject catalogue, persisted in Hive.
///
/// A subject an admin added here used to live in a plain map, so it disappeared
/// on the next refresh and any exam created afterwards was missing it. The
/// standard curriculum lists are written into the box the first time it is
/// opened and are editable from then on — they are the offline catalogue, not a
/// mask over one.
class InMemorySubjectCatalogRepository implements SubjectCatalogRepository {
  InMemorySubjectCatalogRepository() {
    for (final c in _curricula) {
      if (_store.read(c).isEmpty) {
        persistInBackground(
          _store.put(c, seedSubjects(c)),
          'the $c subject catalogue',
        );
      }
    }
  }

  static const _curricula = [
    CurriculumType.junior,
    CurriculumType.middle,
    CurriculumType.board,
    CurriculumType.cambridge,
  ];

  final _store = JsonListStore<ExamSubject>(
    HiveBoxes.examSubjects,
    encode: examSubjectToJson,
    decode: examSubjectFromJson,
  );

  @override
  Future<List<ExamSubject>> fetchSubjects(String curriculumType) async =>
      _store.read(curriculumType);

  @override
  Future<void> addSubject({
    required String curriculumType,
    required String name,
    double maxMarks = 100,
  }) async {
    final subject = ExamSubject(
      subjectId: name.toLowerCase().replaceAll(RegExp(r'\s+'), '_'),
      subjectName: name,
      maxMarks: maxMarks,
    );
    final current = _store.read(curriculumType);
    if (current.any((s) => s.subjectId == subject.subjectId)) return;
    await _store.put(curriculumType, [...current, subject]);
  }
}

// ── Board ────────────────────────────────────────────────────────────────────

/// Board groups + registry, persisted in Hive.
///
/// It started with three invented groups ("Pre-Medical A", "Pre-Engineering A",
/// "Computer A") that no school had created, and kept everything the admin
/// added in a plain list that emptied on the next refresh. It now starts empty
/// and keeps what is entered.
class InMemoryBoardRepository implements BoardRepository {
  final _groups = JsonBoxStore<BoardGroup>(
    HiveBoxes.boardGroups,
    encode: boardGroupToJson,
    decode: boardGroupFromJson,
    idOf: (g) => g.id,
  );
  final _registry = JsonBoxStore<BoardRegistryEntry>(
    HiveBoxes.boardRegistry,
    encode: boardRegistryToJson,
    decode: boardRegistryFromJson,
    idOf: (e) => e.id,
  );

  @override
  Future<List<BoardGroup>> fetchGroups() async => _groups.readAll();

  @override
  Future<void> addGroup({
    required String name,
    required String groupType,
    required String classType,
  }) async {
    await _groups.put(
      BoardGroup(
        id: 'bg-${DateTime.now().microsecondsSinceEpoch}',
        schoolId: _schoolId,
        name: name,
        groupType: groupType,
        classType: classType,
      ),
    );
  }

  @override
  Future<void> toggleLock(String groupId) async {
    final group = _groups.readAll().where((g) => g.id == groupId).firstOrNull;
    if (group == null) return;
    await _groups.put(group.copyWith(locked: !group.locked));
  }

  @override
  Future<List<BoardRegistryEntry>> fetchRegistry() async => _registry.readAll();

  @override
  Future<void> registerStudent({
    required String studentId,
    required String studentName,
    required String boardGroupId,
    required String academicYearId,
    void Function()? onGroupChanged,
  }) async {
    final existing = _registry
        .readAll()
        .where(
          (e) => e.studentId == studentId && e.academicYearId == academicYearId,
        )
        .firstOrNull;
    if (existing != null) {
      if (existing.boardGroupId != boardGroupId) {
        // Group changed for this year → prior marks would be deleted.
        onGroupChanged?.call();
      }
      await _registry.put(existing.copyWith(boardGroupId: boardGroupId));
      return;
    }
    await _registry.put(
      BoardRegistryEntry(
        id: 'reg-${DateTime.now().microsecondsSinceEpoch}',
        studentId: studentId,
        studentName: studentName,
        boardGroupId: boardGroupId,
        academicYearId: academicYearId,
      ),
    );
  }
}

// ── Cambridge ────────────────────────────────────────────────────────────────

/// Cambridge student × subject enrolments, persisted in Hive so an enrolment
/// survives the refresh that used to erase it.
class InMemoryCambridgeRepository implements CambridgeRepository {
  final _enrollments = JsonBoxStore<CambridgeEnrollment>(
    HiveBoxes.cambridgeEnrollments,
    encode: cambridgeEnrollmentToJson,
    decode: cambridgeEnrollmentFromJson,
    idOf: (e) => e.id,
  );

  @override
  Future<List<CambridgeEnrollment>> fetchEnrollments() async =>
      _enrollments.readAll();

  @override
  Future<void> enroll({
    required String studentId,
    required String studentName,
    required String subjectId,
    required String subjectName,
    required String classType,
    required String academicYearId,
  }) async {
    final dupe = _enrollments.readAll().any(
      (e) =>
          e.studentId == studentId &&
          e.subjectId == subjectId &&
          e.academicYearId == academicYearId,
    );
    if (dupe) return;
    await _enrollments.put(
      CambridgeEnrollment(
        id: 'ce-${DateTime.now().microsecondsSinceEpoch}',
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
  Future<void> unenroll(String enrollmentId) async =>
      _enrollments.delete(enrollmentId);
}

// ── Junior enrichment ────────────────────────────────────────────────────────

/// Merit points, extra classes and syllabus entries, persisted in Hive.
///
/// The constructor used to award a merit point and file a syllabus entry
/// against the first student of the first seeded junior class "so the pages are
/// demoable" — a record about a real-looking pupil that nobody had entered. The
/// stores now start empty and keep what the school actually records.
class InMemoryJuniorEnrichmentRepository implements JuniorEnrichmentRepository {
  final _points = JsonBoxStore<MeritPoint>(
    HiveBoxes.meritPoints,
    encode: meritPointToJson,
    decode: meritPointFromJson,
    idOf: (p) => p.id,
  );
  final _extra = JsonBoxStore<ExtraClassSession>(
    HiveBoxes.extraClasses,
    encode: extraClassToJson,
    decode: extraClassFromJson,
    idOf: (s) => s.id,
  );
  final _syllabus = JsonBoxStore<SyllabusDocument>(
    HiveBoxes.syllabus,
    encode: syllabusToJson,
    decode: syllabusFromJson,
    idOf: (d) => d.id,
  );

  @override
  Future<List<MeritPoint>> fetchPoints() async => _points.readAll();

  @override
  Future<void> addPoint({
    required String studentId,
    required String studentName,
    required String category,
    required int points,
    DateTime? date,
  }) async {
    await _points.put(
      MeritPoint(
        id: 'mp-${DateTime.now().microsecondsSinceEpoch}',
        studentId: studentId,
        studentName: studentName,
        category: category,
        points: points,
        date: date ?? DateTime.now(),
      ),
    );
  }

  @override
  Future<List<ExtraClassSession>> fetchExtraClasses() async => _extra.readAll();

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
    await _extra.put(
      ExtraClassSession(
        id: 'ec-${DateTime.now().microsecondsSinceEpoch}',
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
  Future<List<SyllabusDocument>> fetchSyllabus() async => _syllabus.readAll();

  /// Offline the PDF itself has nowhere durable to live, so the bytes are held
  /// in memory for this session and the record points at them by id. The
  /// metadata row persists either way, and [readSyllabus] says plainly when the
  /// file is not available rather than showing a broken viewer.
  final Map<String, Uint8List> _syllabusFiles = {};

  @override
  Future<void> addSyllabus({
    required String classId,
    required String className,
    required String fileName,
    required Uint8List fileBytes,
  }) async {
    final id = 'syl-${DateTime.now().microsecondsSinceEpoch}';
    _syllabusFiles[id] = fileBytes;
    await _syllabus.put(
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
