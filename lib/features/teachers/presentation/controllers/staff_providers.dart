/// Teachers/Staff module dependency wiring.
///
/// ── PHASE 1: in-memory mock (used when Supabase isn't configured).
/// ── PHASE 2 (now): Supabase-backed, switched automatically via AppConfig.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../data/datasources/staff_remote_data_source.dart';
import '../../data/repositories/mock/in_memory_staff_repository.dart';
import '../../data/repositories/staff_repository_impl.dart';
import '../../domain/entities/teacher_assignment.dart';
import '../../domain/repositories/staff_repository.dart';

final staffRepositoryProvider = Provider<StaffRepository>((ref) {
  if (!AppConfig.isConfigured) {
    return InMemoryStaffRepository();
  }
  final client = ref.watch(supabaseClientProvider);
  final staffDs = StaffRemoteDataSource(client);
  final assignmentDs = TeacherAssignmentRemoteDataSource(client);
  return StaffRepositoryImpl(staffDs, assignmentDs);
});

/// Subject/class assignments for a single staff member (keyed by staffId).
final teacherAssignmentsProvider = FutureProvider.autoDispose
    .family<List<TeacherAssignment>, String>((ref, staffId) async {
  final repo = ref.watch(staffRepositoryProvider);
  final result = await repo.fetchAssignments(staffId);
  return result.fold(
    (failure) => throw failure,
    (assignments) => assignments,
  );
});