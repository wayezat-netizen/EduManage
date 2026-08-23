import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../students/presentation/controllers/student_providers.dart';
import '../../../teachers/domain/entities/teacher_assignment.dart';
import '../../../teachers/presentation/controllers/current_staff_provider.dart';
import '../../../teachers/presentation/controllers/staff_providers.dart';
import '../../data/repositories/mock/in_memory_teacher_remark_repository.dart';
import '../../data/repositories/remote_first_teacher_remark_repository.dart';
import '../../data/repositories/supabase_teacher_remark_repository.dart';
import '../../domain/entities/teacher_remark.dart';
import '../../domain/repositories/teacher_remark_repository.dart';

/// Monthly remarks are written by a teacher and read back by the admin screen
/// and by the student's report card, so they belong in the school database
/// whenever it has the table. The Hive store stays as the offline fallback.
final teacherRemarkRepositoryProvider =
    Provider<TeacherRemarkRepository>((ref) {
  final offline = InMemoryTeacherRemarkRepository();
  if (!AppConfig.isConfigured || !supabaseIsReady) return offline;
  final client = ref.watch(supabaseClientProvider);
  return RemoteFirstTeacherRemarkRepository(
    SupabaseTeacherRemarkRepository(client),
    offline,
    sessionKey: () => client.auth.currentUser?.id,
  );
});

/// The classes whose remarks the signed-in user may write.
///
/// A teacher gets only the classes they are actually assigned to — the same
/// assignment data My Classes and the Timetable read. Admin (who reaches this
/// screen through Academics) keeps the school's full class list.
final remarkClassOptionsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final all = await ref.watch(classesListProvider.future);
  final user = ref.watch(authControllerProvider).valueOrNull;
  if (user == null || user.role != AppRole.teacher) return all;

  final staffId = ref.watch(currentStaffIdProvider);
  if (staffId == null) return const [];

  var assignments = const <TeacherAssignment>[];
  try {
    final result = await ref
        .watch(staffRepositoryProvider)
        .fetchAssignments(staffId);
    assignments = result.getOrElse((_) => const []);
  } catch (_) {
    return const [];
  }

  return [
    for (final row in all)
      if (assignments.any((a) => a.coversClass('${row['id']}', '${row['name']}')))
        row,
  ];
});

final teacherRemarksForClassProvider = FutureProvider.family<
    List<TeacherRemark>, ({String classId, String periodName})>((ref, arg) {
  final repo = ref.watch(teacherRemarkRepositoryProvider);
  return repo.getRemarksForClass(
    classId: arg.classId,
    periodName: arg.periodName,
  );
});

final studentRemarkProvider = FutureProvider.family<
    TeacherRemark?, ({String studentId, String periodName})>((ref, arg) {
  final repo = ref.watch(teacherRemarkRepositoryProvider);
  return repo.getRemarkForStudent(
    studentId: arg.studentId,
    periodName: arg.periodName,
  );
});
