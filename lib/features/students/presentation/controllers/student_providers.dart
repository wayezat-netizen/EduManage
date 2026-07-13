/// Students module (admin) wiring — Phase 1 in-memory, derived from the shared
/// roster so the Students section is consistent with Attendance / Finance /
/// Examination.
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

final studentRepositoryProvider = Provider<StudentRepository>(
  (ref) => MockStudentRepository(),
);

<<<<<<< HEAD
final studentsProvider = FutureProvider.autoDispose<List<Student>>((ref) async {
  return ref.watch(studentRepositoryProvider).getStudents();
});

=======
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
>>>>>>> 6ac226518519a25dcf870ed3d413d73cc0c25f6b
final classesListProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return [
    for (final c in roster.seedClasses) {'id': c.id, 'name': c.name},
  ];
});

final sectionsListProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return [
    for (final s in seedSections) {'id': s.id, 'name': s.name},
  ];
});

/// Alias — students_overview_page.dart references it as `sectionsProvider`.
final sectionsProvider = sectionsListProvider;

/// Students belonging to a single class — powers the Class Roster page.
final classRosterProvider =
    FutureProvider.autoDispose.family<List<Student>, String>((ref, classId) async {
  final students = await ref.watch(studentRepositoryProvider).getStudents();
  return students.where((s) => s.classId == classId).toList();
});

/// Classes for a given section. NOTE: [roster.ClassInfo] doesn't currently
/// carry a sectionId field (only id, name, studentCount, curriculumType), so
/// this returns the full class list regardless of [sectionId] for now. Swap
/// in real filtering once ClassInfo exposes a section reference (or once
/// classes come from Supabase with a proper FK).
final classesForSectionProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, sectionId) async {
  return [
    for (final c in roster.seedClasses) {'id': c.id, 'name': c.name},
  ];
});