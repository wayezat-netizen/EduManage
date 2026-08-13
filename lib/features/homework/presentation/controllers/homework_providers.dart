import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../teachers/domain/entities/teacher_assignment.dart';
import '../../../teachers/presentation/controllers/current_staff_provider.dart';
import '../../../teachers/presentation/controllers/staff_providers.dart';
import '../../data/repositories/mock/in_memory_homework_repository.dart';
import '../../data/repositories/supabase_homework_repository.dart';
import '../../domain/entities/homework_item.dart';
import '../../domain/entities/homework_submission.dart';
import '../../domain/repositories/homework_repository.dart';

final homeworkRepositoryProvider = Provider<HomeworkRepository>((ref) {
  if (!AppConfig.isConfigured || !supabaseIsReady) {
    return InMemoryHomeworkRepository();
  }
  return SupabaseHomeworkRepository(ref.watch(supabaseClientProvider));
});

class HomeworkClassOption {
  const HomeworkClassOption({required this.id, required this.name});

  final String id;
  final String name;
}

class HomeworkCatalog {
  const HomeworkCatalog({required this.classes, required this.subjects});

  final List<HomeworkClassOption> classes;
  final List<String> subjects;
}

String _classLabel(Map<String, dynamic> row) {
  final label = [
    row['class_name'] as String?,
    row['name'] as String?,
  ].whereType<String>().where((s) => s.trim().isNotEmpty).join(' - ');
  return label.isEmpty ? row['id'] as String : label;
}

final currentHomeworkTeacherIdProvider = Provider<String?>((ref) {
  final staff = ref.watch(currentStaffProvider).valueOrNull;
  if (!AppConfig.isConfigured || !supabaseIsReady) {
    return staff?.id;
  }
  final user = ref.watch(authControllerProvider).valueOrNull;
  return staff?.profileId ?? user?.id;
});

final homeworkCatalogProvider =
    FutureProvider.autoDispose<HomeworkCatalog>((ref) async {
  final staffId = ref.watch(currentStaffIdProvider);
  var assignments = <TeacherAssignment>[];
  if (staffId != null) {
    try {
      assignments = await ref.watch(teacherAssignmentsProvider(staffId).future);
    } catch (_) {
      assignments = <TeacherAssignment>[];
    }
  }

  final assignedClasses = {
    for (final a in assignments)
      a.classId.split('|').first: HomeworkClassOption(
        id: a.classId.split('|').first,
        name: a.className,
      ),
  };
  final assignedSubjects = assignments.map((a) => a.subjectName).toSet();

  if (!AppConfig.isConfigured || !supabaseIsReady) {
    return HomeworkCatalog(
      classes: assignedClasses.values.toList(),
      subjects: assignedSubjects.toList()..sort(),
    );
  }

  final client = ref.watch(supabaseClientProvider);

  final sectionRows = await client
      .from('sections')
      .select('id, name, class_name, class_teacher_id')
      .isFilter('deleted_at', null)
      .order('name');
  final subjectRows = await client
      .from('subjects')
      .select('name')
      .isFilter('deleted_at', null)
      .order('name');

  final teacherProfileId = ref.watch(currentHomeworkTeacherIdProvider);
  final filteredLiveClasses = [
    for (final row in sectionRows)
      if (teacherProfileId == null ||
          row['class_teacher_id'] == null ||
          row['class_teacher_id'] == teacherProfileId)
        HomeworkClassOption(
          id: row['id'] as String,
          name: _classLabel(row),
        ),
  ];
  final allLiveClasses = [
    for (final row in sectionRows)
      HomeworkClassOption(
        id: row['id'] as String,
        name: _classLabel(row),
      ),
  ];
  final liveClasses =
      filteredLiveClasses.isEmpty ? allLiveClasses : filteredLiveClasses;
  final liveClassIds = liveClasses.map((c) => c.id).toSet();
  final usableAssignedClasses = {
    for (final entry in assignedClasses.entries)
      if (liveClassIds.contains(entry.key)) entry.key: entry.value,
  };
  final liveSubjects = [
    for (final row in subjectRows)
      if ((row['name'] as String?)?.trim().isNotEmpty ?? false)
        (row['name'] as String).trim(),
  ];
  final subjects = assignedSubjects.isNotEmpty
      ? assignedSubjects.toList()
      : liveSubjects.toSet().toList();
  subjects.sort();

  return HomeworkCatalog(
    classes: usableAssignedClasses.isNotEmpty
        ? usableAssignedClasses.values.toList()
        : liveClasses,
    subjects: subjects,
  );
});

/// Version counter — bumping it forces every dependent provider to re-read
/// from the repository. Mirrors the same pattern used by
/// [HomeworkSubmissionController]/[homeworkSubmissionsProvider] below.
class HomeworkController extends Notifier<int> {
  @override
  int build() => 0;

  Future<String?> assign({
    required String teacherId,
    required String classId,
    required String className,
    required String subjectName,
    required String title,
    required String description,
    required DateTime dueDate,
    String? attachmentName,
    Uint8List? attachmentBytes,
  }) async {
    final result = await ref.read(homeworkRepositoryProvider).assign(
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
    return result.fold(
      (failure) => failure.message,
      (_) {
        state++;
        return null;
      },
    );
  }
}

final homeworkControllerProvider = NotifierProvider<HomeworkController, int>(HomeworkController.new);

/// Homework assigned by ONE specific teacher only (fixes cross-teacher leak).
final teacherHomeworkProvider = FutureProvider.family<List<HomeworkItem>, String>((ref, teacherId) async {
  ref.watch(homeworkControllerProvider);
  final repo = ref.watch(homeworkRepositoryProvider);
  final result = await repo.fetchAllAssignedByTeacher(teacherId);
  return result.fold(
    (failure) => throw failure,
    (list) => list,
  );
});

final classHomeworkProvider = FutureProvider.family<List<HomeworkItem>, String>((ref, classId) async {
  ref.watch(homeworkControllerProvider);
  final repo = ref.watch(homeworkRepositoryProvider);
  final result = await repo.fetchForClass(classId);
  return result.fold(
    (failure) => throw failure,
    (list) => list,
  );
});

class HomeworkSubmissionController extends Notifier<int> {
  @override
  int build() => 0;

  Future<void> submit({
    required String homeworkId,
    required String studentId,
    required String studentName,
    required String fileName,
    required DateTime dueDate,
  }) async {
    final result = await ref.read(homeworkRepositoryProvider).submit(
          homeworkId: homeworkId,
          studentId: studentId,
          studentName: studentName,
          fileName: fileName,
          dueDate: dueDate,
        );
    result.fold(
      (failure) => null,
      (_) => state++,
    );
  }
}

final homeworkSubmissionControllerProvider = NotifierProvider<HomeworkSubmissionController, int>(HomeworkSubmissionController.new);

final homeworkSubmissionsProvider = FutureProvider.family<List<HomeworkSubmission>, String>((ref, homeworkId) async {
  ref.watch(homeworkSubmissionControllerProvider);
  final repo = ref.watch(homeworkRepositoryProvider);
  final result = await repo.submissionsFor(homeworkId);
  return result.fold(
    (failure) => throw failure,
    (list) => list,
  );
});

final hasSubmittedProvider = FutureProvider.family<bool, ({String homeworkId, String studentId})>((ref, args) async {
  ref.watch(homeworkSubmissionControllerProvider);
  final repo = ref.watch(homeworkRepositoryProvider);
  final result = await repo.hasSubmitted(args.homeworkId, args.studentId);
  return result.fold(
    (failure) => throw failure,
    (val) => val,
  );
});
/// Supabase 'documents' bucket private hai, is liye view karne ke liye
/// ek time-limited signed URL banate hain (1 ghanta valid).
final homeworkAttachmentUrlProvider =
    FutureProvider.family<String, String>((ref, attachmentPath) async {
  final client = ref.watch(supabaseClientProvider);
  return client.storage.from('documents').createSignedUrl(attachmentPath, 3600);
});