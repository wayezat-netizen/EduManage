library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../../homework/presentation/controllers/homework_providers.dart';
import '../../../school_setup/presentation/controllers/term_providers.dart';
import '../../data/repositories/mock/in_memory_assessment_repository.dart';
import '../../data/repositories/mock/in_memory_assessment_weightage_repository.dart';
import '../../data/repositories/supabase_assessment_repository.dart';
import '../../data/repositories/supabase_assessment_weightage_repository.dart';
import '../../domain/entities/assessment_item.dart';
import '../../domain/entities/assessment_weightage.dart';
import '../../domain/repositories/assessment_repository.dart';
import '../../domain/repositories/assessment_weightage_repository.dart';

final assessmentRepositoryProvider = Provider<AssessmentRepository>((ref) {
  if (!AppConfig.isConfigured || !supabaseIsReady) {
    return InMemoryAssessmentRepository();
  }
  return SupabaseAssessmentRepository(ref.watch(supabaseClientProvider));
});

final assessmentWeightageRepositoryProvider =
    Provider<AssessmentWeightageRepository>((ref) {
      if (!AppConfig.isConfigured || !supabaseIsReady) {
        return InMemoryAssessmentWeightageRepository();
      }
      return SupabaseAssessmentWeightageRepository(
        ref.watch(supabaseClientProvider),
      );
    });

class AssessmentItemsController extends Notifier<int> {
  @override
  int build() => 0;

  Future<String?> create({
    required String teacherId,
    required String classId,
    required String className,
    required String subjectName,
    required String termId,
    required String termName,
    required AssessmentKind kind,
    required String title,
    String? description,
    required double maxMarks,
    DateTime? dueDate,
  }) async {
    final result = await ref
        .read(assessmentRepositoryProvider)
        .create(
          teacherId: teacherId,
          classId: classId,
          className: className,
          subjectName: subjectName,
          termId: termId,
          termName: termName,
          kind: kind,
          title: title,
          description: description,
          maxMarks: maxMarks,
          dueDate: dueDate,
        );
    return result.fold((failure) => failure.message, (_) {
      state++;
      return null;
    });
  }

  Future<String?> delete(String id) async {
    final result = await ref.read(assessmentRepositoryProvider).delete(id);
    return result.fold((failure) => failure.message, (_) {
      state++;
      return null;
    });
  }
}

final assessmentItemsControllerProvider =
    NotifierProvider<AssessmentItemsController, int>(
      AssessmentItemsController.new,
    );

final teacherAssessmentsProvider = FutureProvider.autoDispose
    .family<List<AssessmentItem>, String>((ref, teacherId) async {
      ref.watch(assessmentItemsControllerProvider);
      final result = await ref
          .watch(assessmentRepositoryProvider)
          .fetchForTeacher(teacherId);
      return result.getOrElse((failure) => throw failure);
    });

/// Everything set for one class — the student's own list of quizzes and
/// assignments, and the read every non-authoring role goes through.
///
/// Scoped by class id and nothing else: a student is served their own class's
/// work, and a class they are not in resolves to that class's list, never to
/// theirs.
final classAssessmentsProvider = FutureProvider.autoDispose
    .family<List<AssessmentItem>, String>((ref, classId) async {
      ref.watch(assessmentItemsControllerProvider);
      final result = await ref
          .watch(assessmentRepositoryProvider)
          .fetchForClass(classId);
      return result.getOrElse((failure) => throw failure);
    });

class AssessmentWeightageController extends AsyncNotifier<AssessmentWeightage> {
  @override
  Future<AssessmentWeightage> build() async {
    final result = await ref
        .watch(assessmentWeightageRepositoryProvider)
        .fetch();
    return result.getOrElse((failure) => throw failure);
  }

  Future<String?> save(AssessmentWeightage value) async {
    final result = await ref
        .read(assessmentWeightageRepositoryProvider)
        .save(value);
    return result.fold((failure) => failure.message, (saved) {
      state = AsyncData(saved);
      return null;
    });
  }
}

final assessmentWeightageControllerProvider =
    AsyncNotifierProvider<AssessmentWeightageController, AssessmentWeightage>(
      AssessmentWeightageController.new,
    );

/// Reuse the existing teacher-class/subject catalog and terms so assessments
/// always target a valid teaching assignment and reporting period.
final assessmentCatalogProvider = homeworkCatalogProvider;
final assessmentTermsProvider = termsProvider;
