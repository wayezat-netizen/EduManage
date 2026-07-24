import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/mock/in_memory_homework_repository.dart';
import '../../domain/entities/homework_item.dart';
import '../../domain/entities/homework_submission.dart';

final homeworkRepositoryProvider = Provider<InMemoryHomeworkRepository>((ref) => InMemoryHomeworkRepository());

/// Version counter — bumping it forces every dependent provider to re-read
/// from the repository. Mirrors the same pattern used by
/// [HomeworkSubmissionController]/[homeworkSubmissionsProvider] below.
class HomeworkController extends Notifier<int> {
  @override
  int build() => 0;

  void assign({
    required String teacherId,
    required String classId,
    required String className,
    required String subjectName,
    required String title,
    required String description,
    required DateTime dueDate,
    String? attachmentName,
    Uint8List? attachmentBytes,
  }) {
    ref.read(homeworkRepositoryProvider).assign(
          teacherId: teacherId,
          classId: classId,
          className: className,
          subjectName: subjectName,
          title: title,
          description: description,
          dueDate: dueDate,
          attachmentName: attachmentName,
          attachmentBytes: attachmentBytes,
        );
    state++;
  }
}

final homeworkControllerProvider = NotifierProvider<HomeworkController, int>(HomeworkController.new);

/// Homework assigned by ONE specific teacher only (fixes cross-teacher leak).
final teacherHomeworkProvider = Provider.family<List<HomeworkItem>, String>((ref, teacherId) {
  ref.watch(homeworkControllerProvider);
  return ref.read(homeworkRepositoryProvider).fetchAllAssignedByTeacher(teacherId);
});

final classHomeworkProvider = Provider.family<List<HomeworkItem>, String>((ref, classId) {
  ref.watch(homeworkControllerProvider);
  return ref.read(homeworkRepositoryProvider).fetchForClass(classId);
});

class HomeworkSubmissionController extends Notifier<int> {
  @override
  int build() => 0;

  void submit({
    required String homeworkId,
    required String studentId,
    required String studentName,
    required String fileName,
    required DateTime dueDate,
  }) {
    ref.read(homeworkRepositoryProvider).submit(
          homeworkId: homeworkId,
          studentId: studentId,
          studentName: studentName,
          fileName: fileName,
          dueDate: dueDate,
        );
    state++;
  }
}

final homeworkSubmissionControllerProvider = NotifierProvider<HomeworkSubmissionController, int>(HomeworkSubmissionController.new);

final homeworkSubmissionsProvider = Provider.family<List<HomeworkSubmission>, String>((ref, homeworkId) {
  ref.watch(homeworkSubmissionControllerProvider);
  return ref.read(homeworkRepositoryProvider).submissionsFor(homeworkId);
});

final hasSubmittedProvider = Provider.family<bool, ({String homeworkId, String studentId})>((ref, args) {
  ref.watch(homeworkSubmissionControllerProvider);
  return ref.read(homeworkRepositoryProvider).hasSubmitted(args.homeworkId, args.studentId);
});