/// Students module (admin) wiring — Phase 1 in-memory, derived from the shared
/// roster so the Students section is consistent with Attendance / Finance /
/// Examination.
///
/// ── PHASE 2 SWAP POINT: replace [studentRepositoryProvider] with the
/// Supabase-backed [SupabaseStudentRepository]; the list/filter providers below
/// depend only on the interface + roster projection.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../data/repositories/mock/mock_registration_repository.dart';
import '../../data/repositories/mock/mock_student_data.dart';
import '../../data/repositories/mock/mock_student_repository.dart';
import '../../data/repositories/mock/mock_transfer_repository.dart';
import '../../domain/entities/registration.dart';
import '../../domain/entities/student.dart';
import '../../domain/entities/student_transfer.dart';
import '../../domain/repositories/registration_repository.dart';
import '../../domain/repositories/student_repository.dart';
import '../../domain/repositories/transfer_repository.dart';

/// ⟵ PHASE-2 SWAP POINT.
final studentRepositoryProvider = Provider<StudentRepository>(
  (ref) => MockStudentRepository(),
);

/// Admission-pipeline repository (Stage-1 registrations + queue actions).
final registrationRepositoryProvider = Provider<RegistrationRepository>(
  (ref) => MockRegistrationRepository(),
);

/// Every student (enrolled + exited). Non-autoDispose so an admission Approve
/// in another screen is reflected when the Students list is next read.
final studentsProvider = FutureProvider<List<Student>>((ref) async {
  return ref.watch(studentRepositoryProvider).getStudents();
});

/// All registrations for the Admission queue.
final registrationsProvider = FutureProvider<List<Registration>>((ref) async {
  return ref.watch(registrationRepositoryProvider).fetchRegistrations();
});

/// Branch-transfer repository (Transferred IN / OUT).
final transferRepositoryProvider = Provider<TransferRepository>(
  (ref) => MockTransferRepository(),
);

/// All transfers (both directions) for the Transferred IN/OUT views.
final transfersProvider = FutureProvider<List<StudentTransfer>>((ref) async {
  return ref.watch(transferRepositoryProvider).fetchTransfers();
});

/// Class options `{id, name}` for the form + filters (from the shared roster).
final classesListProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return [
    for (final c in roster.seedClasses) {'id': c.id, 'name': c.name},
  ];
});

/// Section options `{id, name}` — the curriculum groupings.
final sectionsListProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return [
    for (final s in seedSections) {'id': s.id, 'name': s.name},
  ];
});
