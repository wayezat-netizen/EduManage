/// Examination DI + read providers.
///
/// ── PHASE 1: in-memory mocks (seeded from the shared roster). ── PHASE 2: swap
/// [examRepositoryProvider] / [markRepositoryProvider] to Supabase-backed impls;
/// nothing in presentation changes.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../data/repositories/mock/in_memory_exam_extras.dart';
import '../../data/repositories/mock/in_memory_exam_repository.dart';
import '../../data/repositories/mock/in_memory_mark_repository.dart';
import '../../data/repositories/supabase_exam_repository.dart';
import '../../data/repositories/supabase_mark_repository.dart';
import '../../data/repositories/supabase_syllabus_repository.dart';
import '../../domain/entities/academic_calendar.dart';
import '../../domain/entities/board.dart';
import '../../domain/entities/enrichment.dart';
import '../../domain/entities/exam.dart';
import '../../domain/entities/exam_result.dart';
import '../../domain/entities/mark.dart';
import '../../domain/repositories/exam_extras_repositories.dart';
import '../../domain/repositories/exam_repository.dart';
import '../../domain/repositories/mark_repository.dart';
import '../../../school_setup/presentation/controllers/term_providers.dart'
    as setup;
import '../../../school_setup/domain/entities/term.dart' as setup;
import '../../../attendance/domain/entities/class_info.dart';
import '../../../attendance/presentation/controllers/attendance_providers.dart';
import '../../../cmr/presentation/controllers/cmr_providers.dart'
    show cmrClassRosterProvider;
import '../../../students/presentation/controllers/student_providers.dart'
    as roster;

/// ⟵ PHASE-2 SWAP POINT.
final examRepositoryProvider = Provider<ExamRepository>((ref) {
  if (!AppConfig.isConfigured || !supabaseIsReady) {
    return InMemoryExamRepository();
  }
  return SupabaseExamRepository(ref.watch(supabaseClientProvider));
});

/// ⟵ PHASE-2 SWAP POINT.
final markRepositoryProvider = Provider<MarkRepository>((ref) {
  if (!AppConfig.isConfigured || !supabaseIsReady) {
    return InMemoryMarkRepository();
  }
  return SupabaseMarkRepository(ref.watch(supabaseClientProvider));
});

/// Incremented after a marks save. Dashboard and results read providers watch
/// this lightweight revision so their aggregates refresh without a restart.
final marksRevisionProvider = StateProvider<int>((ref) => 0);

// ── Curriculum-specific extras (audit §B.3/§B.8) ─────────────────────────────

final academicCalendarRepositoryProvider = Provider<AcademicCalendarRepository>(
  (ref) => InMemoryAcademicCalendarRepository(),
);
final subjectCatalogRepositoryProvider = Provider<SubjectCatalogRepository>(
  (ref) => InMemorySubjectCatalogRepository(),
);
final boardRepositoryProvider = Provider<BoardRepository>(
  (ref) => InMemoryBoardRepository(),
);
final cambridgeRepositoryProvider = Provider<CambridgeRepository>(
  (ref) => InMemoryCambridgeRepository(),
);
final juniorEnrichmentRepositoryProvider = Provider<JuniorEnrichmentRepository>(
  (ref) {
    final offline = InMemoryJuniorEnrichmentRepository();
    if (!AppConfig.isConfigured || !supabaseIsReady) return offline;
    // Syllabus PDFs live in Supabase Storage + `syllabus_documents`; the rest
    // of the enrichment log has no live table and stays offline.
    return SupabaseSyllabusRepository(
      ref.watch(supabaseClientProvider),
      offline,
    );
  },
);

final academicYearsProvider = FutureProvider<List<AcademicYear>>(
  (ref) => ref.watch(academicCalendarRepositoryProvider).fetchYears(),
);
/// The school's terms, as the Examination module needs them (both dates
/// required, since report periods are built from the months they span).
///
/// Prefers the terms an admin actually defined on School Setup → Terms, which
/// is the one place terms are created. Before this the two modules kept
/// separate lists: a term added by the admin never appeared in Marks Entry or
/// on any performance sheet, and the module's own list came from a seed nobody
/// had entered.
final termsProvider = FutureProvider<List<Term>>((ref) async {
  List<setup.Term> defined = const [];
  try {
    defined = await ref.watch(setup.termsProvider.future);
  } catch (_) {
    defined = const [];
  }
  final dated = [
    for (final t in defined)
      if (t.startDate != null && t.endDate != null)
        Term(
          id: t.id,
          academicYearId: t.academicYearId,
          name: t.name,
          startDate: t.startDate!,
          endDate: t.endDate!,
        ),
  ];
  if (dated.isNotEmpty) return dated;
  // Nothing defined yet (or defined without dates) — fall back to the module's
  // own calendar so the report screens still have a period to work with.
  return ref.watch(academicCalendarRepositoryProvider).fetchTerms();
});
final subjectCatalogProvider = FutureProvider.family<List<ExamSubject>, String>(
  (ref, curriculum) =>
      ref.watch(subjectCatalogRepositoryProvider).fetchSubjects(curriculum),
);
final boardGroupsProvider = FutureProvider<List<BoardGroup>>(
  (ref) => ref.watch(boardRepositoryProvider).fetchGroups(),
);
final boardRegistryProvider = FutureProvider<List<BoardRegistryEntry>>(
  (ref) => ref.watch(boardRepositoryProvider).fetchRegistry(),
);
final cambridgeEnrollmentsProvider = FutureProvider<List<CambridgeEnrollment>>(
  (ref) => ref.watch(cambridgeRepositoryProvider).fetchEnrollments(),
);
final meritPointsProvider = FutureProvider<List<MeritPoint>>(
  (ref) => ref.watch(juniorEnrichmentRepositoryProvider).fetchPoints(),
);
final extraClassesProvider = FutureProvider<List<ExtraClassSession>>(
  (ref) => ref.watch(juniorEnrichmentRepositoryProvider).fetchExtraClasses(),
);
final syllabusProvider = FutureProvider<List<SyllabusDocument>>(
  (ref) => ref.watch(juniorEnrichmentRepositoryProvider).fetchSyllabus(),
);

/// Computed results for an exam: one [StudentExamResult] per student, built from
/// the exam's subjects + all recorded marks (blank subjects allowed). Aggregation
/// lives here so Results and Report Card share it. autoDispose so it recomputes
/// after marks are saved and the screen is revisited.
final examResultsProvider = FutureProvider.autoDispose
    .family<List<StudentExamResult>, Exam>((ref, exam) async {
      final result = await ref
          .watch(markRepositoryProvider)
          .fetchExamMarks(exam.id);
      final marks = result.getOrElse((failure) => throw failure);

      final bySubject =
          <String, Map<String, Mark>>{}; // studentId → subjectId → mark
      final names = <String, String>{};
      for (final m in marks) {
        (bySubject[m.studentId] ??= {})[m.subjectId] = m;
        names[m.studentId] = m.studentName;
      }

      // A report card must be selectable for every active member of the exam's
      // class, not only the students who already have a saved mark. This also
      // lets a teacher open a student's blank card before entering marks.
      final enrolled = await ref.watch(roster.studentsProvider.future);
      final studentsById = {
        for (final student in enrolled)
          if (student.status == 'active' && student.classId == exam.classId)
            student.id: student.fullName,
      };
      final studentIds = <String>{...studentsById.keys, ...bySubject.keys};

      return [
        for (final studentId in studentIds)
          StudentExamResult(
            studentId: studentId,
            studentName:
                studentsById[studentId] ?? names[studentId] ?? 'Student',
            curriculumType: exam.curriculumType,
            scores: [
              for (final subj in exam.subjects)
                SubjectScore(
                  subjectName: subj.subjectName,
                  maxMarks: subj.maxMarks,
                  obtained:
                      bySubject[studentId]?[subj.subjectId]?.marksObtained,
                  curriculumType: exam.curriculumType,
                ),
            ],
          ),
      ]..sort((a, b) => a.studentName.compareTo(b.studentName));
    });

/// One student's report-card result for an exam (null if not in the exam).
final reportCardProvider = FutureProvider.autoDispose
    .family<StudentExamResult?, ({Exam exam, String studentId})>((
      ref,
      args,
    ) async {
      final results = await ref.watch(examResultsProvider(args.exam).future);
      for (final r in results) {
        if (r.studentId == args.studentId) return r;
      }
      return null;
    });

/// The Student role's own exam (their class's term exam). Drives the read-only
/// Marks & Grades and Report Card screens.
final studentExamProvider = FutureProvider.autoDispose.family<Exam?, String>((
  ref,
  studentId,
) async {
  final result = await ref
      .watch(examRepositoryProvider)
      .examForStudent(studentId);
  return result.getOrElse((failure) => throw failure);
});

// ── Live roster lookups ─────────────────────────────────────────────────────
//
// The Examination screens used to read `seedClasses` / `seedRosters()` directly
// out of the offline attendance seed, so every class picker and student picker
// in the module offered pupils and sections that do not exist in the school's
// database — and omitted the ones that do. These resolve the same questions
// against the live data instead, reusing the pickers Attendance and CMR use.

/// The school's classes on one curriculum track, scoped to what the signed-in
/// role may see.
final curriculumClassesProvider = FutureProvider.autoDispose
    .family<List<ClassInfo>, String>((ref, curriculum) async {
      final classes = await ref.watch(teacherClassesProvider.future);
      return [
        for (final c in classes)
          if (c.curriculumType == curriculum) c,
      ];
    });

/// Every currently populated section in the school. Admin enrichment forms use
/// this rather than a teacher-scoped/curriculum-scoped picker: points and extra
/// lessons must be recordable for every enrolled student.
final enrolledClassesProvider =
    FutureProvider.autoDispose<List<ClassInfo>>((ref) async {
  final rows = await ref.watch(roster.populatedClassesListProvider.future);
  return [
    for (final row in rows)
      ClassInfo(
        id: row['id'] as String,
        name: row['name'] as String,
        studentCount: row['studentCount'] as int,
        curriculumType: 'junior',
      ),
  ];
});

/// Every student on one curriculum track, as `(id, name)` rows ordered by name.
/// Powers the module's "pick a student" dropdowns.
final curriculumStudentsProvider = FutureProvider.autoDispose
    .family<List<({String id, String name, String classId})>, String>((
      ref,
      curriculum,
    ) async {
      final classes = await ref.watch(curriculumClassesProvider(curriculum).future);
      final rows = <({String id, String name, String classId})>[];
      for (final c in classes) {
        final roster = await ref.watch(cmrClassRosterProvider(c.id).future);
        for (final s in roster) {
          rows.add((id: s.id, name: s.name, classId: c.id));
        }
      }
      rows.sort((a, b) => a.name.compareTo(b.name));
      return rows;
    });

/// The ids of every student on one curriculum track — an O(1) membership test
/// for the module's filtered tables.
final curriculumStudentIdsProvider = FutureProvider.autoDispose
    .family<Set<String>, String>((ref, curriculum) async {
      final students =
          await ref.watch(curriculumStudentsProvider(curriculum).future);
      return {for (final s in students) s.id};
    });
