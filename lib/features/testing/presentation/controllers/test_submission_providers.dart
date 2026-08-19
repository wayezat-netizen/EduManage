/// Test-submission wiring: repository, teacher/student/admin read providers,
/// and a controller for submit/grade actions.
///
/// -- PHASE-2 SWAP POINT: replace [testSubmissionRepositoryProvider]'s body
/// with a Supabase Storage + Postgres impl. Nothing in presentation changes.
library;

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../../teacher/presentation/controllers/teacher_dashboard_controller.dart';
import '../../data/repositories/mock/in_memory_test_submission_repository.dart';
import '../../domain/entities/test_submission.dart';
import '../../domain/repositories/test_submission_repository.dart';

final testSubmissionRepositoryProvider = Provider<TestSubmissionRepository>(
  (ref) => InMemoryTestSubmissionRepository(),
);

/// All submissions belonging to classes the signed-in teacher teaches.
final teacherSubmissionsProvider =
    FutureProvider.autoDispose<List<TestSubmission>>((ref) async {
  final sum = await ref.watch(teacherDashboardControllerProvider.future);
  final myClassIds = sum.classes.map((c) => c.id).toSet();

  final result = await ref.watch(testSubmissionRepositoryProvider).fetchAll();
  final all = result.getOrElse((_) => []);
  return all.where((s) => myClassIds.contains(s.classId)).toList();
});

/// A single student's own submissions (Student portal).
final studentSubmissionsProvider = FutureProvider.autoDispose
    .family<List<TestSubmission>, String>((ref, studentId) async {
  final result = await ref
      .watch(testSubmissionRepositoryProvider)
      .fetchForStudent(studentId);
  return result.getOrElse((_) => []);
});

/// Recently-graded submissions across the whole school (Admin portal feed).
final recentGradedSubmissionsProvider =
    FutureProvider.autoDispose<List<TestSubmission>>((ref) async {
  final result = await ref.watch(testSubmissionRepositoryProvider).fetchAll();
  final all = result.getOrElse((_) => []);
  final graded = all.where((s) => s.status == 'graded').toList()
    ..sort((a, b) => (b.gradedAt ?? b.submittedAt)
        .compareTo(a.gradedAt ?? a.submittedAt));
  return graded;
});

/// Subjects actually being taught to this student's class. Bridges the two
/// levels the schema uses: teacher_subject_assignments.class_id -> sections.id,
/// while students.class_id -> classes.id. So: find every section under this
/// class, then every assignment for those sections.
final classSubjectsProvider =
    FutureProvider.autoDispose.family<List<String>, String>((ref, classId) async {
  if (!AppConfig.isConfigured || !supabaseIsReady) return const [];
  final client = ref.watch(supabaseClientProvider);

  // Step 1: sections under this class.
  final sectionRows = await client
      .from('sections')
      .select('id')
      .eq('class_id', classId)
      .isFilter('deleted_at', null);
  final sectionIds = (sectionRows as List).map((r) => r['id'] as String).toList();
  if (sectionIds.isEmpty) return const [];

  // Step 2: assignments for those sections.
  final rows = await client
      .from('teacher_subject_assignments')
      .select('subject_name')
      .inFilter('class_id', sectionIds)
      .isFilter('deleted_at', null);
  final names = (rows as List)
      .map((r) => r['subject_name'] as String)
      .toSet()
      .toList()
    ..sort();
  return names;
});

class TestSubmissionController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> submitTest({
    required String studentId,
    required String studentName,
    required String classId,
    required String className,
    required String subjectName,
    required String fileName,
    Uint8List? fileBytes,
  }) async {
    await ref.read(testSubmissionRepositoryProvider).submit(
          studentId: studentId,
          studentName: studentName,
          classId: classId,
          className: className,
          subjectName: subjectName,
          fileName: fileName,
          fileBytes: fileBytes,
        );
    ref.invalidate(teacherSubmissionsProvider);
    ref.invalidate(studentSubmissionsProvider(studentId));
  }

  Future<void> gradeTest({
    required String submissionId,
    required String studentId,
    required double marksObtained,
    required String remarks,
  }) async {
    await ref.read(testSubmissionRepositoryProvider).grade(
          submissionId: submissionId,
          marksObtained: marksObtained,
          remarks: remarks,
        );
    ref.invalidate(teacherSubmissionsProvider);
    ref.invalidate(studentSubmissionsProvider(studentId));
    ref.invalidate(recentGradedSubmissionsProvider);
  }
}

final testSubmissionControllerProvider =
    AsyncNotifierProvider<TestSubmissionController, void>(
  TestSubmissionController.new,
);