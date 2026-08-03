/// Teachers/Staff module dependency wiring.
///
/// ── PHASE 1: in-memory mock (used when Supabase isn't configured).
/// ── PHASE 2 (now): Supabase-backed, switched automatically via AppConfig.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../../students/presentation/controllers/student_providers.dart';
import '../../data/datasources/staff_remote_data_source.dart';
import '../../data/repositories/mock/in_memory_staff_repository.dart';
import '../../data/repositories/staff_repository_impl.dart';
import '../../domain/entities/teacher_assignment.dart';
import '../../domain/repositories/staff_repository.dart';

final staffRepositoryProvider = Provider<StaffRepository>((ref) {
  if (!AppConfig.isConfigured || !supabaseIsReady) {
    return InMemoryStaffRepository();
  }
  final client = ref.watch(supabaseClientProvider);
  final staffDs = StaffRemoteDataSource(client);
  final assignmentDs = TeacherAssignmentRemoteDataSource(client);
  return StaffRepositoryImpl(staffDs, assignmentDs);
});

/// Subject options `{id, name}` for the assignment form.
///
/// When the school database is live these must be real `subjects` rows — the
/// assignment table stores `subject_id` as a uuid, so the offline placeholder
/// ids (`subj-eng`…) would be rejected. Gated on the same probe the roster uses
/// (see [studentsAreRemoteProvider]): both tables sit behind the same RLS.
final subjectOptionsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      if (await ref.watch(studentsAreRemoteProvider.future)) {
        final rows = await ref
            .watch(supabaseClientProvider)
            .from('subjects')
            .select('id, name')
            .isFilter('deleted_at', null)
            .order('name');
        return [
          for (final r in rows) {'id': r['id'], 'name': r['name']},
        ];
      }
      return [
        for (final name in offlineSubjectNames) {'id': name, 'name': name},
      ];
    });

/// The offline subject catalogue the assignment form falls back to.
const offlineSubjectNames = <String>[
  'English',
  'Mathematics',
  'Physics',
  'Chemistry',
  'Biology',
  'Computer Science',
  'Urdu',
];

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