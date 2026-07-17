/// Controller for a curriculum's exam list (Examination screen). Holds the
/// exams for one `curriculumType` and exposes "Start Term Examination".
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/exam.dart';
import 'exam_providers.dart';

class ExamListController extends FamilyAsyncNotifier<List<Exam>, String> {
  @override
  Future<List<Exam>> build(String curriculumType) async {
    final result = await ref
        .watch(examRepositoryProvider)
        .fetchExams(curriculumType);
    return result.getOrElse((failure) => throw failure);
  }

  /// Generates per-class exams for [termName] in this curriculum. Returns the
  /// result so the page can surface success/"already exists" to the user.
  Future<Either<Failure, List<Exam>>> startTerm(String termName) async {
    final result = await ref
        .read(examRepositoryProvider)
        .startTerm(curriculumType: arg, termName: termName);
    if (result.isRight()) {
      state = const AsyncLoading();
      final reload = await ref.read(examRepositoryProvider).fetchExams(arg);
      state = reload.match(
        (failure) => AsyncError(failure, StackTrace.current),
        AsyncData.new,
      );
    }
    return result;
  }
}

final examListControllerProvider =
    AsyncNotifierProvider.family<ExamListController, List<Exam>, String>(
      ExamListController.new,
    );
