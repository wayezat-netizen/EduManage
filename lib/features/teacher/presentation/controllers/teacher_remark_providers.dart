import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/mock/in_memory_teacher_remark_repository.dart';
import '../../domain/entities/teacher_remark.dart';
import '../../domain/repositories/teacher_remark_repository.dart';

final teacherRemarkRepositoryProvider =
    Provider<TeacherRemarkRepository>((ref) {
  return InMemoryTeacherRemarkRepository();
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
