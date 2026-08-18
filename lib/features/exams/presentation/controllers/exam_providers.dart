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
final termsProvider = FutureProvider<List<Term>>(
  (ref) => ref.watch(academicCalendarRepositoryProvider).fetchTerms(),
);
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

      return [
        for (final studentId in bySubject.keys)
          StudentExamResult(
            studentId: studentId,
            studentName: names[studentId]!,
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
